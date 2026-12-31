import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/features/format.dart';

void main() {
  group('money', () {
    test('formats zero and sub-rupee amounts exactly', () {
      expect(money(0), '₹0.00');
      expect(money(1), '₹0.01');
      expect(money(99), '₹0.99');
    });

    test('formats whole rupees with two decimals', () {
      expect(money(100), '₹1.00');
      expect(money(1050), '₹10.50');
      expect(money(245000), '₹2,450.00');
    });

    test('groups digits Indian-style (last three, then pairs)', () {
      expect(money(100000), '₹1,000.00');
      expect(money(1000000), '₹10,000.00');
      expect(money(10000000), '₹1,00,000.00');
      expect(money(12345678), '₹1,23,456.78');
      expect(money(123456789), '₹12,34,567.89');
      expect(money(100000000), '₹10,00,000.00');
      expect(money(999999999), '₹99,99,999.99');
    });

    test('puts the minus before the rupee symbol for negatives', () {
      expect(money(-1), '-₹0.01');
      expect(money(-100), '-₹1.00');
      expect(money(-12345678), '-₹1,23,456.78');
    });

    test('handles the largest 64-bit integer without floating point', () {
      // 9223372036854775807 paise = 92233720368547758.07 rupees.
      expect(money(9223372036854775807), '₹92,23,37,20,36,85,47,758.07');
    });

    test('groups digits international-style in triplets', () {
      expect(
        money(0, grouping: NumberGrouping.international),
        '₹0.00',
      );
      expect(
        money(12345678, grouping: NumberGrouping.international),
        '₹123,456.78',
      );
      expect(
        money(123456789, grouping: NumberGrouping.international),
        '₹1,234,567.89',
      );
      expect(
        money(-12345678, grouping: NumberGrouping.international),
        '-₹123,456.78',
      );
      expect(
        money(9223372036854775807, grouping: NumberGrouping.international),
        '₹92,233,720,368,547,758.07',
      );
    });
  });

  group('NumberFormatPolicy', () {
    test('defaults safely for missing or invalid preferences', () {
      final empty = NumberFormatPolicy.fromPrefs(const {});
      expect(empty.grouping, NumberGrouping.indian);
      expect(empty.percentDecimals, 0);

      final invalid = NumberFormatPolicy.fromPrefs(const {
        numberGroupingKey: 'european',
        percentPrecisionKey: '5',
      });
      expect(invalid.grouping, NumberGrouping.indian);
      expect(invalid.percentDecimals, 0);

      final configured = NumberFormatPolicy.fromPrefs(const {
        numberGroupingKey: 'international',
        percentPrecisionKey: '2',
      });
      expect(configured.grouping, NumberGrouping.international);
      expect(configured.percentDecimals, 2);
    });
  });

  group('formatPercentRatio', () {
    test('formats 0, 1, and 2 decimal places using exact integer rounding', () {
      expect(formatPercentRatio(2, 3, decimals: 0), '67%');
      expect(formatPercentRatio(2, 3, decimals: 1), '66.7%');
      expect(formatPercentRatio(2, 3, decimals: 2), '66.67%');
      expect(formatPercentRatio(1, 3, decimals: 0), '33%');
      expect(formatPercentRatio(1, 3, decimals: 1), '33.3%');
      expect(formatPercentRatio(1, 3, decimals: 2), '33.33%');
    });

    test('handles zero, non-positive total, negatives, and large values', () {
      expect(formatPercentRatio(0, 100, decimals: 0), '0%');
      expect(formatPercentRatio(0, 100, decimals: 1), '0.0%');
      expect(formatPercentRatio(0, 100, decimals: 2), '0.00%');
      expect(formatPercentRatio(50, 0, decimals: 2), '0.00%');
      expect(formatPercentRatioOrNull(50, 0, decimals: 2), isNull);

      // Clamped negative matches existing budget/share behavior.
      expect(formatPercentRatio(-25, 100, decimals: 1), '0.0%');
      // Unclamped preserves sign.
      expect(
        formatPercentRatio(-1, 3, decimals: 2, clampNegative: false),
        '-33.33%',
      );

      // Large 64-bit integer values without overflow or float drift.
      expect(
        formatPercentRatio(
          9223372036854775806,
          9223372036854775807,
          decimals: 2,
        ),
        '100.00%',
      );
      expect(
        formatPercentRatio(79999, 100000, decimals: 2),
        '80.00%',
      );
    });
  });

  group('decimal', () {
    test('formats plain rupees with exactly two decimals', () {
      expect(decimal(0), '0.00');
      expect(decimal(1), '0.01');
      expect(decimal(99), '0.99');
      expect(decimal(100), '1.00');
      expect(decimal(1050), '10.50');
      expect(decimal(12345678), '123456.78');
      expect(decimal(999999999), '9999999.99');
    });

    test('keeps the sign and adds no symbol or grouping', () {
      expect(decimal(-1), '-0.01');
      expect(decimal(-1050), '-10.50');
      expect(decimal(-12345678), '-123456.78');
    });

    test('handles the smallest 64-bit integer', () {
      // -9223372036854775808 paise = -92233720368547758.08 rupees.
      expect(decimal(-9223372036854775808), '-92233720368547758.08');
    });
  });

  group('dayLabel', () {
    test('formats day, abbreviated month, and year', () {
      expect(dayLabel(DateTime(2026, 1, 2)), '2 Jan 2026');
      expect(dayLabel(DateTime(2024, 2, 29)), '29 Feb 2024');
      expect(dayLabel(DateTime(2025, 12, 31)), '31 Dec 2025');
    });

    test('ignores time of day', () {
      expect(dayLabel(DateTime(2026, 6, 5, 23, 59, 59)), '5 Jun 2026');
      expect(dayLabel(DateTime(2026, 6, 5)), '5 Jun 2026');
    });

    test('covers every month abbreviation', () {
      const expected = <String>[
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      for (var month = 1; month <= 12; month++) {
        expect(
          dayLabel(DateTime(2026, month, 15)),
          '15 ${expected[month - 1]} 2026',
        );
      }
    });
  });
}
