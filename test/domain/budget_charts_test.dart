import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/domain/budget_charts.dart';
import 'package:mindful_spend/domain/ledger.dart';

void main() {
  Entry purchase({
    required DateTime date,
    required int amount,
    String accountId = 'bank',
    String categoryId = 'groceries',
    List<Line>? lines,
  }) => Entry(
    id: newId(),
    kind: 'purchase',
    accountId: accountId,
    amount: amount,
    date: date,
    lines: lines ?? [Line(categoryId, amount)],
  );

  group('linearPaceTarget', () {
    test('starts at 0 and ends exactly at limit', () {
      expect(linearPaceTarget(300000, 0, 31), 0);
      expect(linearPaceTarget(300000, 15, 31), 150000);
      expect(linearPaceTarget(300000, 30, 31), 300000);
    });

    test('uses half-up integer rounding without floats', () {
      expect(linearPaceTarget(100, 1, 4), 33);
      expect(linearPaceTarget(100, 2, 4), 67);
      expect(linearPaceTarget(100, 3, 4), 100);
    });

    test('returns 0 when limit is non-positive', () {
      expect(linearPaceTarget(0, 5, 31), 0);
      expect(linearPaceTarget(-100, 5, 31), 0);
    });
  });

  group('BudgetPaceProjection', () {
    test('computes cumulative spend, pace targets, endpoints, and today', () {
      final start = DateTime(2026, 4, 1);
      final end = DateTime(2026, 4, 11); // 10 days: index 0..9
      final period = (start: start, end: end);
      final today = DateTime(2026, 4, 4); // index 3
      final book = Ledger(
        anchor: 1,
        cycleLimits: {localDateKey(start): 90000}, // ₹900 over 9 intervals
        entries: [
          purchase(date: DateTime(2026, 4, 1), amount: 5000),
          purchase(date: DateTime(2026, 4, 2), amount: 15000),
          // Day 3 (Apr 3) has no spending -> cumulative holds flat at 20000
          purchase(date: DateTime(2026, 4, 4), amount: 25000),
          // Future entry beyond today is excluded from pace curve
          purchase(date: DateTime(2026, 4, 8), amount: 50000),
          // Non-purchase entries are ignored
          Entry(
            id: newId(),
            kind: 'income',
            accountId: 'bank',
            amount: 100000,
            date: DateTime(2026, 4, 2),
            lines: const [Line('salary', 100000)],
          ),
        ],
      );

      final pace = BudgetPaceProjection.fromLedger(book, period, today);

      expect(pace.hasLimit, isTrue);
      expect(pace.cycleDayCount, 10);
      expect(pace.todayIndex, 3);
      expect(pace.days.length, 4);
      expect(
        pace.days.map((d) => d.cumulativeSpent).toList(),
        [5000, 20000, 20000, 45000],
      );
      expect(pace.paceLineEndpoints, (
        startDayIndex: 0,
        startAmount: 0,
        endDayIndex: 9,
        endAmount: 90000,
      ));
      expect(pace.paceTargetAtLastDay, 30000);
      expect(pace.paceDelta, 15000);
      expect(pace.pacePositionLabel, 'ahead of pace');
    });

    test('omits limit and pace targets when limit is zero', () {
      final start = DateTime(2026, 4, 1);
      final end = DateTime(2026, 4, 6);
      final period = (start: start, end: end);
      final book = Ledger(
        entries: [purchase(date: DateTime(2026, 4, 2), amount: 12000)],
      );

      final pace = BudgetPaceProjection.fromLedger(
        book,
        period,
        DateTime(2026, 4, 3),
      );

      expect(pace.hasLimit, isFalse);
      expect(pace.paceLineEndpoints, isNull);
      expect(pace.paceTargetAtLastDay, isNull);
      expect(pace.paceDelta, isNull);
      expect(pace.pacePositionLabel, 'no limit set');
      expect(pace.days.every((d) => d.paceTarget == null), isTrue);
      expect(pace.days.map((d) => d.cumulativeSpent).toList(), [0, 12000, 12000]);
    });

    test('filters selected category cap and respects split allocations', () {
      final start = DateTime(2026, 4, 1);
      final end = DateTime(2026, 4, 5);
      final period = (start: start, end: end);
      final book = Ledger(
        cycleLimits: {localDateKey(start): 100000},
        categoryCaps: {
          localDateKey(start): {'groceries': 40000},
        },
        entries: [
          purchase(
            date: DateTime(2026, 4, 1),
            amount: 30000,
            lines: const [
              Line('groceries', 12000),
              Line('dining', 18000),
            ],
          ),
          purchase(
            date: DateTime(2026, 4, 2),
            amount: 8000,
            categoryId: 'dining',
          ),
        ],
      );

      final catPace = BudgetPaceProjection.fromLedger(
        book,
        period,
        DateTime(2026, 4, 3),
        categoryId: 'groceries',
      );

      expect(catPace.limit, 40000);
      expect(catPace.spent, 12000);
      expect(catPace.paceTargetAtLastDay, 26667);
      expect(catPace.paceDelta, -14667);
      expect(catPace.pacePositionLabel, 'behind pace');
    });

    test('respects account scope and empty cycles stay flat at zero', () {
      final start = DateTime(2026, 4, 1);
      final end = DateTime(2026, 4, 4);
      final period = (start: start, end: end);
      final book = Ledger(
        entries: [
          purchase(
            date: DateTime(2026, 4, 1),
            amount: 10000,
            accountId: 'bank',
          ),
          purchase(
            date: DateTime(2026, 4, 2),
            amount: 5000,
            accountId: 'cash',
          ),
        ],
      );

      final cashOnly = BudgetPaceProjection.fromLedger(
        book,
        period,
        DateTime(2026, 4, 3),
        accountId: 'cash',
      );
      expect(cashOnly.spent, 5000);
      expect(cashOnly.days.map((d) => d.cumulativeSpent).toList(), [
        0,
        5000,
        5000,
      ]);

      final empty = BudgetPaceProjection.fromLedger(
        Ledger(),
        period,
        DateTime(2026, 4, 3),
      );
      expect(empty.spent, 0);
      expect(empty.days.every((d) => d.cumulativeSpent == 0), isTrue);
      expect(empty.maxAmount, 10000);
    });
  });

  group('BudgetOverlayProjection', () {
    test('orders curves oldest-first with fading opacity and current on top', () {
      final start = DateTime(2026, 4, 1);
      final period = (start: start, end: DateTime(2026, 5, 1));
      final today = DateTime(2026, 4, 5);
      final book = Ledger(
        anchor: 1,
        cycleLimits: {localDateKey(start): 50000},
        entries: [
          // Current cycle (Apr)
          purchase(date: DateTime(2026, 4, 2), amount: 25000),
          // Previous cycle (Mar)
          purchase(date: DateTime(2026, 3, 2), amount: 15000),
          // Two cycles ago (Feb)
          purchase(date: DateTime(2026, 2, 10), amount: 40000),
          // Three cycles ago (Jan)
          purchase(date: DateTime(2026, 1, 1), amount: 10000),
        ],
      );

      final overlay = BudgetOverlayProjection.fromLedger(
        book,
        period,
        today,
        pastCycleCount: 3,
      );

      expect(overlay.curves.length, 4);
      expect(overlay.curves.map((c) => c.cycleOffset).toList(), [-3, -2, -1, 0]);
      expect(overlay.curves.last.isCurrent, isTrue);
      expect(overlay.curves.last.opacity, 1.0);
      // Strictly increasing opacity toward current cycle
      for (var i = 0; i < overlay.curves.length - 1; i++) {
        expect(overlay.curves[i].opacity, lessThan(overlay.curves[i + 1].opacity));
      }
      // Current curve stops at today (index 4 = 5 days)
      expect(overlay.curves.last.days.length, 5);
      expect(overlay.curves.last.totalSpent, 25000);
      // Past cycles cover their full length
      expect(overlay.curves[1].cycleDayCount, 28); // Feb 2026
      expect(overlay.curves[2].cycleDayCount, 31); // Mar 2026
      expect(overlay.comparisonSummaryLabel, 'ahead of recent cycle pace');
    });

    test('filters selected category and account across past cycles', () {
      final start = DateTime(2026, 4, 1);
      final period = (start: start, end: DateTime(2026, 5, 1));
      final book = Ledger(
        anchor: 1,
        entries: [
          purchase(
            date: DateTime(2026, 4, 1),
            amount: 5000,
            accountId: 'cash',
            categoryId: 'coffee',
          ),
          purchase(
            date: DateTime(2026, 4, 1),
            amount: 9000,
            accountId: 'bank',
            categoryId: 'coffee',
          ),
          purchase(
            date: DateTime(2026, 3, 1),
            amount: 7000,
            accountId: 'cash',
            categoryId: 'coffee',
          ),
          purchase(
            date: DateTime(2026, 3, 1),
            amount: 30000,
            accountId: 'cash',
            categoryId: 'groceries',
          ),
        ],
      );

      final overlay = BudgetOverlayProjection.fromLedger(
        book,
        period,
        DateTime(2026, 4, 3),
        categoryId: 'coffee',
        accountId: 'cash',
        pastCycleCount: 1,
      );

      expect(overlay.curves.length, 2);
      expect(overlay.curves.first.totalSpent, 7000);
      expect(overlay.curves.last.totalSpent, 5000);
      expect(overlay.comparisonSummaryLabel, 'behind recent cycle pace');
    });
  });
}
