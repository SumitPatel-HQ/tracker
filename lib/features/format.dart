library;

const inrCurrencyLabel = 'Indian rupee (INR)';

/// Preference key for INR digit grouping (`indian` or `international`).
const numberGroupingKey = 'number_grouping';

/// Preference key for percentage decimal precision (`0`, `1`, or `2`).
const percentPrecisionKey = 'percent_precision';

/// Supported INR digit grouping styles for display only.
enum NumberGrouping {
  indian('indian', 'Indian'),
  international('international', 'International');

  const NumberGrouping(this.value, this.label);
  final String value;
  final String label;

  static NumberGrouping fromPref(String? raw) =>
      raw == international.value ? international : indian;
}

/// Supported percentage decimal places for display only.
const percentPrecisionOptions = <int>[0, 1, 2];

/// Pure display policy for INR grouping and percentage precision.
///
/// Never changes storage precision, input parsing, balances, split validation,
/// or budget status band decisions.
class NumberFormatPolicy {
  const NumberFormatPolicy({
    this.grouping = NumberGrouping.indian,
    this.percentDecimals = 0,
  });

  static const defaults = NumberFormatPolicy();

  final NumberGrouping grouping;
  final int percentDecimals;

  factory NumberFormatPolicy.fromPrefs(Map<String, String> prefs) {
    final parsed = int.tryParse(prefs[percentPrecisionKey] ?? '');
    final decimals = parsed != null && percentPrecisionOptions.contains(parsed)
        ? parsed
        : 0;
    return NumberFormatPolicy(
      grouping: NumberGrouping.fromPref(prefs[numberGroupingKey]),
      percentDecimals: decimals,
    );
  }
}

/// Formats [paise] as rupees with fixed two decimals and the chosen [grouping].
///
/// Defaults to Indian grouping: `₹1,23,456.78`.
/// International grouping produces: `₹123,456.78`.
/// Negative amounts put the minus before the symbol: `-₹1,23,456.78`.
String money(int paise, {NumberGrouping grouping = NumberGrouping.indian}) {
  final parts = _split(paise);
  final sign = parts.negative ? '-' : '';
  final grouped = switch (grouping) {
    NumberGrouping.indian => _groupIndian(parts.rupees),
    NumberGrouping.international => _groupInternational(parts.rupees),
  };
  return '$sign₹$grouped.${parts.fraction}';
}

/// Formats an exact ratio `(part / total) * 100` using half-up integer math.
///
/// Uses [BigInt] so large values never lose precision or overflow 64-bit ints.
/// When [clampNegative] is `true` (default), negative [part] values display as
/// `0%` (matching existing budget and category share behavior). When `false`,
/// negative ratios preserve the leading `-` sign.
///
/// Returns `null` when [total] is `<= 0`.
String? formatPercentRatioOrNull(
  int part,
  int total, {
  int decimals = 0,
  bool clampNegative = true,
}) {
  if (total <= 0) return null;
  final clampedDecimals = decimals.clamp(0, 2);
  final isNegative = !clampNegative && part < 0;
  final numerator = clampNegative
      ? (part < 0 ? 0 : part)
      : (part < 0 ? BigInt.from(part).abs() : BigInt.from(part));
  final p = numerator is BigInt ? numerator : BigInt.from(numerator as int);
  final t = BigInt.from(total);
  final multiplier = switch (clampedDecimals) {
    0 => BigInt.from(100),
    1 => BigInt.from(1000),
    _ => BigInt.from(10000),
  };
  final scaled = (p * multiplier + (t ~/ BigInt.two)) ~/ t;
  final sign = isNegative && scaled > BigInt.zero ? '-' : '';
  if (clampedDecimals == 0) {
    return '$sign$scaled%';
  }
  final divisor = BigInt.from(clampedDecimals == 1 ? 10 : 100);
  final whole = scaled ~/ divisor;
  final frac = (scaled % divisor).toString().padLeft(clampedDecimals, '0');
  return '$sign$whole.$frac%';
}

/// Formats `(part / total) * 100` with half-up rounding, returning zero when
/// [total] is `<= 0`.
String formatPercentRatio(
  int part,
  int total, {
  int decimals = 0,
  bool clampNegative = true,
}) {
  final clampedDecimals = decimals.clamp(0, 2);
  return formatPercentRatioOrNull(
        part,
        total,
        decimals: clampedDecimals,
        clampNegative: clampNegative,
      ) ??
      switch (clampedDecimals) {
        0 => '0%',
        1 => '0.0%',
        _ => '0.00%',
      };
}

/// Formats [paise] as plain rupees with exactly two decimals: `123456.78`.
///
/// No currency symbol and no digit grouping.
String decimal(int paise) {
  final parts = _split(paise);
  final sign = parts.negative ? '-' : '';
  return '$sign${parts.rupees}.${parts.fraction}';
}

/// English abbreviated month names, indexed by `month - 1`.
const monthAbbreviations = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats [date] as e.g. `2 Jan 2026` (day, abbreviated month, year).
String dayLabel(DateTime date) =>
    '${date.day} ${monthAbbreviations[date.month - 1]} ${date.year}';

/// Formats [date] in ISO calendar form, e.g. `2026-01-02`.
String isoDayLabel(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Formats a month as e.g. `Jun 2026`.
String monthYearLabel(int year, int month) =>
    '${monthAbbreviations[month - 1]} $year';

/// Splits [paise] into sign, whole-rupee digits, and two fraction digits.
///
/// Works on the decimal string so even the minimum 64-bit integer (whose
/// absolute value is not representable) formats correctly, with no
/// floating-point involvement.
({bool negative, String rupees, String fraction}) _split(int paise) {
  final raw = paise.toString();
  final negative = raw.startsWith('-');
  final digits = negative ? raw.substring(1) : raw;
  final padded = digits.padLeft(3, '0');
  return (
    negative: negative,
    rupees: padded.substring(0, padded.length - 2),
    fraction: padded.substring(padded.length - 2),
  );
}

/// Groups [rupees] (plain digits) Indian-style: last three digits, then
/// pairs — e.g. `1234567` becomes `12,34,567`.
String _groupIndian(String rupees) {
  if (rupees.length <= 3) return rupees;
  final groups = <String>[rupees.substring(rupees.length - 3)];
  var head = rupees.substring(0, rupees.length - 3);
  while (head.length > 2) {
    groups.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  groups.insert(0, head);
  return groups.join(',');
}

/// Groups [rupees] (plain digits) international-style in triplets from the
/// right — e.g. `1234567` becomes `1,234,567`.
String _groupInternational(String rupees) {
  if (rupees.length <= 3) return rupees;
  final groups = <String>[];
  var head = rupees;
  while (head.length > 3) {
    groups.insert(0, head.substring(head.length - 3));
    head = head.substring(0, head.length - 3);
  }
  groups.insert(0, head);
  return groups.join(',');
}
