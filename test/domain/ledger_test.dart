import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/domain/ledger.dart';

void main() {
  group('newId', () {
    test('produces distinct RFC 4122 v4 UUIDs', () {
      final uuidV4 = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      final ids = List<String>.generate(100, (_) => newId());
      for (final id in ids) {
        expect(uuidV4.hasMatch(id), isTrue, reason: 'Invalid UUID v4: $id');
      }
      expect(ids.toSet().length, 100);
    });
  });

  group('parseMoney (RULE-001)', () {
    test('parses valid integer, decimal, grouped, and signed INR values', () {
      expect(parseMoney('0'), 0);
      expect(parseMoney('0.00'), 0);
      expect(parseMoney('-0.00'), 0);
      expect(parseMoney('0.01'), 1);
      expect(parseMoney('.5'), 50);
      expect(parseMoney('.05'), 5);
      expect(parseMoney('10'), 1000);
      expect(parseMoney('10.5'), 1050);
      expect(parseMoney('10.50'), 1050);
      expect(parseMoney('  2450.00  '), 245000);
      expect(parseMoney('₹2,450.00'), 245000);
      expect(parseMoney('₹1,23,456.78'), 12345678);
      expect(parseMoney('1,234,567.89'), 123456789);
      expect(parseMoney('-10.50'), -1050);
      expect(parseMoney('-₹1,234.50'), -123450);
      expect(parseMoney('+50.25'), 5025);
      expect(parseMoney('92233720368547758.07'), 9223372036854775807);
      expect(parseMoney('-92233720368547758.08'), -9223372036854775808);
    });

    test('rejects invalid, >2 decimals, malformed grouping, and overflow', () {
      expect(parseMoney(''), isNull);
      expect(parseMoney('   '), isNull);
      expect(parseMoney('-'), isNull);
      expect(parseMoney('₹'), isNull);
      expect(parseMoney('.'), isNull);
      expect(parseMoney('10.'), isNull);
      expect(parseMoney('10.505'), isNull);
      expect(parseMoney('10.000'), isNull);
      expect(parseMoney('1.2.3'), isNull);
      expect(parseMoney('1000,50'), isNull);
      expect(parseMoney('10,5'), isNull);
      expect(parseMoney('1,,000'), isNull);
      expect(parseMoney('-₹-10'), isNull);
      expect(parseMoney('10₹20'), isNull);
      expect(parseMoney('1e2'), isNull);
      expect(parseMoney('abc'), isNull);
      expect(parseMoney('92233720368547758.08'), isNull);
      expect(parseMoney('-92233720368547758.09'), isNull);
    });
  });

  group('evenSplit & remaining (RULE-002, RULE-003, T03)', () {
    test('T03: splits 10000 paise evenly across 3 rows in stable order', () {
      final split = evenSplit(10000, 3);
      expect(split, [3334, 3333, 3333]);
      expect(remaining(10000, split), 0);
    });

    test('handles exact division and remainder < n boundary', () {
      expect(evenSplit(9000, 3), [3000, 3000, 3000]);
      expect(evenSplit(2, 3), [1, 1, 0]);
      expect(evenSplit(0, 3), [0, 0, 0]);
      expect(evenSplit(500, 1), [500]);
    });

    test('throws on negative total or non-positive count', () {
      expect(() => evenSplit(-1, 2), throwsArgumentError);
      expect(() => evenSplit(100, 0), throwsArgumentError);
      expect(() => evenSplit(100, -3), throwsArgumentError);
    });

    test(
      'remaining detects balanced, +1 short, and -1 over allocations (E01)',
      () {
        expect(remaining(245000, [160000, 65000, 20000]), 0);
        expect(remaining(245000, [160000, 65000, 19999]), 1);
        expect(remaining(245000, [160000, 65000, 20001]), -1);
        expect(remaining(500, const []), 500);
      },
    );
  });

  group('cycleStart & shiftCycle (RULE-008, T06, E06)', () {
    test('T06: clamps anchor 31 in leap year 2024 from original anchor', () {
      final c1 = DateTime(2024, 1, 31);
      final c2 = shiftCycle(c1, 31, 1);
      final c3 = shiftCycle(c2, 31, 1);
      final c4 = shiftCycle(c3, 31, 1);
      final c5 = shiftCycle(c4, 31, 1);

      expect(c2, DateTime(2024, 2, 29));
      expect(c3, DateTime(2024, 3, 31));
      expect(c4, DateTime(2024, 4, 30));
      expect(c5, DateTime(2024, 5, 31));

      expect(shiftCycle(c1, 31, 2), DateTime(2024, 3, 31));
      expect(shiftCycle(c1, 31, 3), DateTime(2024, 4, 30));
      expect(shiftCycle(c5, 31, -3), DateTime(2024, 2, 29));
    });

    test('T06: clamps anchor 31 in non-leap year 2025', () {
      expect(shiftCycle(DateTime(2025, 1, 31), 31, 1), DateTime(2025, 2, 28));
      expect(shiftCycle(DateTime(2025, 2, 28), 31, 1), DateTime(2025, 3, 31));
      expect(cycleStart(DateTime(2025, 2, 27), 31), DateTime(2025, 1, 31));
      expect(cycleStart(DateTime(2025, 2, 28), 31), DateTime(2025, 2, 28));
      expect(cycleStart(DateTime(2025, 3, 30), 31), DateTime(2025, 2, 28));
      expect(cycleStart(DateTime(2025, 3, 31), 31), DateTime(2025, 3, 31));
    });

    test('E06: boundary date 2024-02-29 belongs to Cycle 2 only', () {
      expect(
        cycleStart(DateTime(2024, 2, 28, 23, 59, 59), 31),
        DateTime(2024, 1, 31),
      );
      expect(
        cycleStart(DateTime(2024, 2, 29, 0, 0, 0), 31),
        DateTime(2024, 2, 29),
      );
      expect(
        cycleStart(DateTime(2024, 3, 30, 23, 59, 59), 31),
        DateTime(2024, 2, 29),
      );
      expect(cycleStart(DateTime(2024, 3, 31), 31), DateTime(2024, 3, 31));
    });

    test('handles year wrap backward and forward', () {
      expect(cycleStart(DateTime(2025, 1, 10), 15), DateTime(2024, 12, 15));
      expect(shiftCycle(DateTime(2024, 12, 15), 15, 1), DateTime(2025, 1, 15));
      expect(shiftCycle(DateTime(2025, 1, 15), 15, -1), DateTime(2024, 12, 15));
    });

    test('rejects anchors outside 1..31', () {
      expect(() => cycleStart(DateTime(2025, 1, 1), 0), throwsArgumentError);
      expect(() => cycleStart(DateTime(2025, 1, 1), 32), throwsArgumentError);
      expect(() => shiftCycle(DateTime(2025, 1, 1), 0, 1), throwsArgumentError);
    });
  });

  group('BudgetStatus (RULE-009)', () {
    test('handles zero limit without division by zero', () {
      const status = BudgetStatus(50000, 0);
      expect(status.percent, isNull);
      expect(status.label, 'No Limit Set');
      expect(status.left, -50000);
      expect(status.fraction, 0.0);
    });

    test('uses half-up integer rounding for percent', () {
      expect(const BudgetStatus(4750, 10000).percent, 48);
      expect(const BudgetStatus(5625, 10000).percent, 56);
      expect(const BudgetStatus(9483, 10000).percent, 95);
    });

    test('evaluates status bands on exact integer minor units', () {
      const justUnder = BudgetStatus(799950, 800000);
      expect(justUnder.percent, 100);
      expect(justUnder.label, 'Nearing Limit');
      expect(justUnder.left, 50);
      expect(justUnder.fraction, closeTo(0.9999375, 1e-9));

      const exact = BudgetStatus(800000, 800000);
      expect(exact.percent, 100);
      expect(exact.label, 'Over Budget');
      expect(exact.left, 0);
      expect(exact.fraction, 1.0);

      const over = BudgetStatus(900000, 800000);
      expect(over.percent, 113);
      expect(over.label, 'Over Budget');
      expect(over.left, -100000);
      expect(over.fraction, 1.0);

      const nearingExact = BudgetStatus(640000, 800000);
      expect(nearingExact.percent, 80);
      expect(nearingExact.label, 'Nearing Limit');

      const belowThreshold = BudgetStatus(639999, 800000);
      expect(belowThreshold.percent, 80);
      expect(belowThreshold.label, 'On Track');
    });

    test('handles large values without int64 overflow', () {
      const huge = BudgetStatus(100000000000000000, 100000000000000000);
      expect(huge.percent, 100);
      expect(huge.label, 'Over Budget');
    });
  });

  group('Ledger projections & validateEntry (T01, T04, E07, E08, E11)', () {
    test('T01 + T04 + archived account balance remain in owned', () {
      const bank = Account(
        id: 'bank',
        name: 'HDFC',
        kind: 'bank',
        isDefault: true,
      );
      const cash = Account(id: 'cash', name: 'Cash', kind: 'cash');
      const old = Account(id: 'old', name: 'Old', kind: 'bank', archived: true);

      final ledger = Ledger(
        anchor: 1,
        accounts: const [bank, cash, old],
        categories: const [
          Category(
            id: 'groc',
            name: 'Groceries',
            kind: 'expense',
            icon: 'basket',
          ),
          Category(
            id: 'house',
            name: 'Household',
            kind: 'expense',
            icon: 'home',
          ),
          Category(
            id: 'care',
            name: 'Personal Care',
            kind: 'expense',
            icon: 'spa',
          ),
          Category(id: 'sal', name: 'Salary', kind: 'income', icon: 'payments'),
        ],
        entries: [
          Entry(
            id: 't1',
            kind: 'transfer',
            date: DateTime(2024, 5, 2),
            accountId: 'bank',
            toId: 'cash',
            amount: 50000,
          ),
          Entry(
            id: 'p1',
            kind: 'purchase',
            date: DateTime(2024, 5, 1),
            accountId: 'bank',
            amount: 245000,
            lines: const [
              Line('groc', 160000),
              Line('house', 65000),
              Line('care', 20000),
            ],
          ),
          Entry(
            id: 'o2',
            kind: 'opening',
            date: DateTime(2024, 5, 1),
            accountId: 'old',
            amount: 12345,
          ),
          Entry(
            id: 'o1',
            kind: 'opening',
            date: DateTime(2024, 5, 1),
            accountId: 'bank',
            amount: 1000000,
          ),
        ],
        cycleLimits: const {'2024-05-01': 800000},
        categoryCaps: const {
          '2024-05-01': {'groc': 300000, 'house': 200000},
        },
      );

      expect(ledger.balance('bank'), 705000);
      expect(ledger.balance('cash'), 50000);
      expect(ledger.balance('old'), 12345);
      // Owned balance includes archived account and nets transfer to 0.
      expect(ledger.owned, 767345);

      // E07: category caps do not inflate total limit.
      expect(ledger.limit(DateTime(2024, 5, 1)), 800000);
      expect(ledger.limit(DateTime(2024, 5, 1, 14, 30)), 800000);
      expect(ledger.limit(DateTime(2024, 5, 1), 'groc'), 300000);
      expect(ledger.limit(DateTime(2024, 5, 1), 'care'), 0);
      expect(ledger.limit(DateTime(2024, 6, 1)), 0);
    });

    test(
      'validateEntry rejects unbalanced purchase/income/zero-row/bad transfer',
      () {
        expect(
          () => validateEntry(
            Entry(
              id: 'e1',
              kind: 'purchase',
              date: DateTime(2024, 5, 1),
              accountId: 'bank',
              amount: 245000,
              lines: const [
                Line('groc', 160000),
                Line('house', 65000),
                Line('care', 19999),
              ],
            ),
          ),
          throwsArgumentError,
        );

        // Zero-row allocation rejected (RULE-003).
        expect(
          () => validateEntry(
            Entry(
              id: 'e2',
              kind: 'purchase',
              date: DateTime(2024, 5, 1),
              accountId: 'bank',
              amount: 2,
              lines: const [Line('groc', 1), Line('house', 1), Line('care', 0)],
            ),
          ),
          throwsArgumentError,
        );

        // E11: mismatched income posting vs allocation sum rejected.
        expect(
          () => validateEntry(
            Entry(
              id: 'e3',
              kind: 'income',
              date: DateTime(2024, 5, 1),
              accountId: 'bank',
              amount: 500000,
              lines: const [Line('sal', 499999)],
            ),
          ),
          throwsArgumentError,
        );

        // Transfer to self rejected.
        expect(
          () => validateEntry(
            Entry(
              id: 'e4',
              kind: 'transfer',
              date: DateTime(2024, 5, 1),
              accountId: 'bank',
              toId: 'bank',
              amount: 50000,
            ),
          ),
          throwsArgumentError,
        );

        // Deferred V1.5 refund kind rejected.
        expect(
          () => validateEntry(
            Entry(
              id: 'e5',
              kind: 'refund',
              date: DateTime(2024, 5, 1),
              accountId: 'bank',
              amount: 1000,
            ),
          ),
          throwsArgumentError,
        );

        // Zero opening/correction rejected.
        expect(
          () => validateEntry(
            Entry(
              id: 'e6',
              kind: 'correction',
              date: DateTime(2024, 5, 1),
              accountId: 'bank',
              amount: 0,
            ),
          ),
          throwsArgumentError,
        );
      },
    );
  });
}
