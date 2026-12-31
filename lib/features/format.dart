library;

/// Formats [paise] as Indian-grouped rupees: `₹1,23,456.78`.
///
/// Negative amounts put the minus before the symbol: `-₹1,23,456.78`.
String money(int paise) {
  final parts = _split(paise);
  final sign = parts.negative ? '-' : '';
  return '$sign₹${_groupIndian(parts.rupees)}.${parts.fraction}';
}

/// Formats [paise] as plain rupees with exactly two decimals: `123456.78`.
///
/// No currency symbol and no digit grouping.
String decimal(int paise) {
  final parts = _split(paise);
  final sign = parts.negative ? '-' : '';
  return '$sign${parts.rupees}.${parts.fraction}';
}

/// Formats [date] as e.g. `2 Jan 2026` (day, abbreviated month, year).
String dayLabel(DateTime date) {
  const months = <String>[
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
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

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
