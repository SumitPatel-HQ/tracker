import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/domain/insights_report.dart';
import 'package:mindful_spend/domain/ledger.dart';

void main() {
  Entry purchase({
    required DateTime date,
    required int amount,
    required String category,
    String accountId = 'bank',
  }) => Entry(
    id: newId(),
    kind: 'purchase',
    accountId: accountId,
    amount: amount,
    date: date,
    lines: [Line(category, amount)],
  );

  Entry income({
    required DateTime date,
    required int amount,
    required String category,
    String accountId = 'bank',
  }) => Entry(
    id: newId(),
    kind: 'income',
    accountId: accountId,
    amount: amount,
    date: date,
    lines: [Line(category, amount)],
  );

  Entry transfer({
    required DateTime date,
    required int amount,
    String from = 'bank',
    String to = 'cash',
  }) => Entry(
    id: newId(),
    kind: 'transfer',
    accountId: from,
    toId: to,
    amount: amount,
    date: date,
  );

  Ledger sampleLedger({int anchor = 1, List<Entry> entries = const []}) =>
      Ledger(
        anchor: anchor,
        accounts: const [
          Account(id: 'bank', name: 'Bank', kind: 'bank'),
          Account(id: 'cash', name: 'Cash', kind: 'cash'),
        ],
        categories: const [
          Category(id: 'food', name: 'Food', kind: 'expense', icon: 'food'),
          Category(
            id: 'groceries',
            name: 'Groceries',
            kind: 'expense',
            icon: 'groceries',
          ),
          Category(
            id: 'transit',
            name: 'Transit',
            kind: 'expense',
            icon: 'transit',
          ),
          Category(id: 'home', name: 'Home', kind: 'expense', icon: 'home'),
          Category(id: 'bills', name: 'Bills', kind: 'expense', icon: 'bills'),
          Category(
            id: 'health',
            name: 'Health',
            kind: 'expense',
            icon: 'health',
          ),
          Category(id: 'fun', name: 'Fun', kind: 'expense', icon: 'fun'),
          Category(
            id: 'salary',
            name: 'Salary',
            kind: 'income',
            icon: 'salary',
          ),
          Category(id: 'bonus', name: 'Bonus', kind: 'income', icon: 'salary'),
        ],
        entries: entries,
      );

  group('DailyTrendProjection', () {
    test('computes per-period spent, income, and cumulative running net', () {
      final today = DateTime(2026, 6, 4);
      final period = (start: DateTime(2026, 6, 1), end: DateTime(2026, 6, 10));
      final book = sampleLedger(
        entries: [
          income(date: DateTime(2026, 6, 1), amount: 50000, category: 'salary'),
          purchase(date: DateTime(2026, 6, 1), amount: 12000, category: 'food'),
          purchase(
            date: DateTime(2026, 6, 2),
            amount: 8000,
            category: 'groceries',
          ),
          // Day 3 has zero activity
          income(date: DateTime(2026, 6, 4), amount: 10000, category: 'bonus'),
          purchase(date: DateTime(2026, 6, 4), amount: 25000, category: 'home'),
          // Transfer should be ignored in spending/income
          transfer(date: DateTime(2026, 6, 2), amount: 9999),
          // Future day must be excluded
          purchase(date: DateTime(2026, 6, 5), amount: 7777, category: 'food'),
        ],
      );

      final trend = DailyTrendProjection.build(book, period, today);

      expect(trend.days, [
        DateTime(2026, 6, 1),
        DateTime(2026, 6, 2),
        DateTime(2026, 6, 3),
        DateTime(2026, 6, 4),
      ]);
      expect(trend.spent, [12000, 8000, 0, 25000]);
      expect(trend.income, [50000, 0, 0, 10000]);
      expect(trend.cumulativeNet, [38000, 30000, 30000, 15000]);
      expect(trend.totalSpent, 45000);
      expect(trend.totalIncome, 60000);
      expect(trend.totalNet, 15000);
      expect(trend.peakSpent, 25000);
      expect(trend.maxPerPeriod, 50000);
      expect(trend.hasData, isTrue);
    });

    test('respects account scope and empty state', () {
      final today = DateTime(2026, 6, 2);
      final period = (start: DateTime(2026, 6, 1), end: DateTime(2026, 6, 3));
      final book = sampleLedger(
        entries: [
          purchase(
            date: DateTime(2026, 6, 1),
            amount: 10000,
            category: 'food',
            accountId: 'bank',
          ),
          purchase(
            date: DateTime(2026, 6, 2),
            amount: 4000,
            category: 'food',
            accountId: 'cash',
          ),
        ],
      );

      final cashOnly = DailyTrendProjection.build(
        book,
        period,
        today,
        account: 'cash',
      );
      expect(cashOnly.spent, [0, 4000]);
      expect(cashOnly.totalSpent, 4000);

      final empty = DailyTrendProjection.build(sampleLedger(), period, today);
      expect(empty.hasData, isFalse);
      expect(empty.totalSpent, 0);
      expect(empty.totalIncome, 0);
    });
  });

  group('CycleSeries', () {
    test(
      'returns at least 6 cycles oldest-to-newest with exact cumulative net',
      () {
        final today = DateTime(2026, 6, 15);
        final book = sampleLedger(
          anchor: 1,
          entries: [
            income(
              date: DateTime(2026, 1, 5),
              amount: 100000,
              category: 'salary',
            ),
            purchase(
              date: DateTime(2026, 1, 10),
              amount: 40000,
              category: 'food',
            ),
            // Feb: zero income, spending only
            purchase(
              date: DateTime(2026, 2, 12),
              amount: 30000,
              category: 'bills',
            ),
            // Mar: zero activity
            // Apr: cash account only
            purchase(
              date: DateTime(2026, 4, 2),
              amount: 5000,
              category: 'transit',
              accountId: 'cash',
            ),
            // Jun: income + expense
            income(
              date: DateTime(2026, 6, 1),
              amount: 50000,
              category: 'salary',
            ),
            purchase(
              date: DateTime(2026, 6, 10),
              amount: 20000,
              category: 'groceries',
            ),
            // Transfer must not affect totals
            transfer(date: DateTime(2026, 6, 11), amount: 9000),
          ],
        );

        final series = CycleSeries.build(book, today, cycleCount: 6);
        expect(series.points.length, 6);
        expect(series.points.first.period.start, DateTime(2026, 1, 1));
        expect(series.points.last.period.start, DateTime(2026, 6, 1));

        // Jan: +100000 - 40000 = +60000 (cum: 60000)
        // Feb: 0 - 30000 = -30000 (cum: 30000)
        // Mar: 0 (cum: 30000)
        // Apr: 0 - 5000 = -5000 (cum: 25000)
        // May: 0 (cum: 25000)
        // Jun: +50000 - 20000 = +30000 (cum: 55000)
        expect(series.points.map((p) => p.spent), [
          40000,
          30000,
          0,
          5000,
          0,
          20000,
        ]);
        expect(series.points.map((p) => p.income), [
          100000,
          0,
          0,
          0,
          0,
          50000,
        ]);
        expect(series.points.map((p) => p.cumulativeNet), [
          60000,
          30000,
          30000,
          25000,
          25000,
          55000,
        ]);
        expect(series.totalSpent, 95000);
        expect(series.totalIncome, 150000);
        expect(series.totalNet, 55000);

        final bankOnly = CycleSeries.build(
          book,
          today,
          cycleCount: 6,
          account: 'bank',
        );
        expect(bankOnly.points[3].spent, 0);
        expect(bankOnly.totalSpent, 90000);
      },
    );

    test('loads older cycles on demand and clamps anchor 31 properly', () {
      final today = DateTime(2026, 3, 15);
      final book = sampleLedger(anchor: 31);
      final series = CycleSeries.build(book, today, cycleCount: 12);
      expect(series.points.length, 12);
      expect(series.hasData, isFalse);
      // Cycle containing 2026-03-15 with anchor 31 starts 2026-02-28
      expect(series.points.last.period.start, DateTime(2026, 2, 28));
      expect(series.points.last.period.end, DateTime(2026, 3, 31));
    });
  });

  group('HeatmapSeries', () {
    test('groups days by month, marks zero and future days, scopes account', () {
      final today = DateTime(2026, 6, 10);
      final book = sampleLedger(
        entries: [
          purchase(date: DateTime(2026, 6, 1), amount: 1000, category: 'food'),
          purchase(date: DateTime(2026, 6, 5), amount: 10000, category: 'home'),
          // Future day inside June
          purchase(date: DateTime(2026, 6, 20), amount: 50000, category: 'fun'),
          // Older month (May)
          purchase(
            date: DateTime(2026, 5, 15),
            amount: 4000,
            category: 'bills',
            accountId: 'cash',
          ),
        ],
      );

      final map = HeatmapSeries.build(book, today, monthCount: 2);
      expect(map.months.length, 2);
      expect(map.months.first.label, 'Jun 2026');
      expect(map.months.last.label, 'May 2026');

      final june = map.months.first;
      expect(june.days.length, 30);
      expect(june.days[0].spent, 1000);
      expect(june.days[0].intensity, greaterThan(0));
      expect(june.days[0].isFuture, isFalse);
      // Zero-spend day
      expect(june.days[1].spent, 0);
      expect(june.days[1].intensity, 0);
      expect(june.days[1].isFuture, isFalse);
      // Peak day
      expect(june.days[4].spent, 10000);
      expect(june.days[4].intensity, 4);
      // Future day must never appear as spending
      expect(june.days[19].isFuture, isTrue);
      expect(june.days[19].spent, 0);
      expect(june.days[19].intensity, 0);
      expect(june.totalSpent, 11000);

      final bankOnly = HeatmapSeries.build(
        book,
        today,
        monthCount: 2,
        account: 'bank',
      );
      expect(bankOnly.months.last.totalSpent, 0);
    });
  });

  group('CategoryRingData', () {
    test('groups >5 or <=4% slices into Other and computes half-up %', () {
      final book = sampleLedger();
      final ring = CategoryRingData.fromTotals(book, {
        'food': 40000,
        'groceries': 25000,
        'transit': 15000,
        'home': 10000,
        'bills': 6000,
        'health': 3000,
        'fun': 1000,
      }, kind: 'purchase');

      expect(ring.total, 100000);
      expect(ring.kind, 'purchase');
      // health (3%) and fun (1%) are <= 4% so they merge into Other (4%)
      expect(ring.slices.length, 6);
      expect(ring.slices.first.label, 'Food');
      expect(ring.slices.first.percent, 40);
      expect(ring.slices.last.label, 'Other');
      expect(ring.slices.last.ids, {'health', 'fun'});
      expect(ring.slices.last.value, 4000);
      expect(ring.slices.last.percent, 4);
    });

    test('builds income ring with same rules and handles large integers', () {
      final book = sampleLedger();
      final ring = CategoryRingData.fromTotals(book, {
        'salary': 4000000000000000000,
        'bonus': 4000000000000000000,
      }, kind: 'income');

      expect(ring.kind, 'income');
      expect(ring.total, 8000000000000000000);
      expect(ring.slices.length, 2);
      expect(ring.slices[0].label, 'Salary');
      expect(ring.slices[0].percent, 50);
      expect(ring.slices[1].label, 'Bonus');
      expect(ring.slices[1].percent, 50);
    });
  });
}
