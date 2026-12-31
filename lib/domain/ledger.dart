/// Pure-Dart V1.0 domain models and canonical financial rules for Mindful Spend.
///
/// Zero Flutter or Drift imports. All monetary amounts are exact 64-bit integer
/// minor units (paise for INR) per `docs/FINANCIAL_LOGIC.md`.
library;

import 'dart:math' as math;

/// Allowed account kinds in V1.0 (`credit_card` awaits `OD-11`).
const Set<String> validAccountKinds = <String>{'bank', 'cash'};

/// Allowed category kinds in V1.0.
const Set<String> validCategoryKinds = <String>{'expense', 'income'};

/// Allowed event kinds in V1.0 (`refund` is deferred to V1.5).
const Set<String> validEventKinds = <String>{
  'opening',
  'purchase',
  'income',
  'transfer',
  'correction',
};

/// Provisional default threshold percentage for `Nearing Limit` (`RULE-009`).
const int budgetWarningPercent = 80;

const int _minInt64 = -9223372036854775808;
const int _maxInt64 = 9223372036854775807;

final math.Random _secureRandom = math.Random.secure();

final RegExp _decimalPattern = RegExp(
  r'^(?:(\d{1,3}(?:,\d{3})+|\d{1,2}(?:,\d{2})*,\d{3}|\d+))?(?:\.(\d{1,2}))?$',
);

/// Generates an RFC 4122 version 4 UUID string using a secure RNG.
String newId() {
  final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant RFC 4122

  String hex(int start, int end) {
    final buffer = StringBuffer();
    for (var i = start; i < end; i++) {
      buffer.write(bytes[i].toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
}

/// Parses a user-entered INR decimal string directly into integer paise.
///
/// Follows `RULE-001`: strictly integer/digit arithmetic (never `double.parse`).
/// Accepts optional surrounding whitespace, optional leading sign (`+`/`-`),
/// optional single `₹` prefix, optional Indian or Western comma grouping in the
/// integer part, and up to 2 fractional digits. Returns `null` for invalid
/// inputs, more than 2 fractional digits, malformed comma grouping, or 64-bit
/// signed integer overflow/underflow.
int? parseMoney(String s) {
  var text = s.trim();
  if (text.isEmpty) return null;

  var negative = false;
  if (text.startsWith('-')) {
    negative = true;
    text = text.substring(1).trimLeft();
  } else if (text.startsWith('+')) {
    text = text.substring(1).trimLeft();
  }

  if (text.startsWith('₹')) {
    text = text.substring(1).trimLeft();
    // Reject duplicate signs like '-₹-10' or '+₹+10'.
    if (text.startsWith('-') || text.startsWith('+')) return null;
  }

  if (text.isEmpty) return null;

  final match = _decimalPattern.firstMatch(text);
  if (match == null) return null;

  final intPartRaw = match.group(1);
  final fracPartRaw = match.group(2);
  if (intPartRaw == null && fracPartRaw == null) return null;

  final intDigits = (intPartRaw ?? '0').replaceAll(',', '');
  final fracDigits = (fracPartRaw ?? '').padRight(2, '0');
  final combined = '${negative ? '-' : ''}$intDigits$fracDigits';

  final parsed = int.tryParse(combined);
  if (parsed != null) return parsed == 0 ? 0 : parsed;

  // Verify exact overflow vs. valid int64 min boundary.
  final big = BigInt.tryParse(combined);
  if (big == null ||
      big < BigInt.from(_minInt64) ||
      big > BigInt.from(_maxInt64)) {
    return null;
  }
  return big.toInt();
}

/// Evenly distributes non-negative [total] minor units across [n] rows.
///
/// Follows `RULE-003` (V1.0): integer floor division plus `+1` paisa to the
/// first `total % n` rows in stable order. Throws [ArgumentError] if [total]
/// is negative or [n] is not positive.
///
/// Note: when `total < n`, trailing rows contain `0`. Per `RULE-003`, those
/// zero rows must be removed or rejected before persisting to the database.
List<int> evenSplit(int total, int n) {
  if (total < 0) {
    throw ArgumentError.value(total, 'total', 'Must be non-negative.');
  }
  if (n <= 0) {
    throw ArgumentError.value(n, 'n', 'Must be positive.');
  }
  final base = total ~/ n;
  final rem = total % n;
  return List<int>.generate(
    n,
    (i) => i < rem ? base + 1 : base,
    growable: false,
  );
}

/// Returns `total - sum(amounts)` using exact integer arithmetic (`RULE-002`).
///
/// Zero means balanced; positive means unallocated remainder; negative means
/// over-allocated.
int remaining(int total, Iterable<int> amounts) {
  return draftRemaining(total, amounts) ??
      (throw ArgumentError('Allocation sum outside range'));
}

int? draftRemaining(int total, Iterable<int> amounts) {
  var diff = BigInt.from(total);
  for (final amount in amounts) {
    diff -= BigInt.from(amount);
  }
  if (!diff.isValidInt) return null;
  return diff.toInt();
}

/// Number of calendar days in `(year, month)`.
int daysInMonth(int year, int month) {
  if (month < 1 || month > 12) {
    throw ArgumentError.value(month, 'month', 'Must be between 1 and 12.');
  }
  return DateTime(year, month + 1, 0).day;
}

/// Formats [date] as a DST-safe local calendar date key (`YYYY-MM-DD`).
String localDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Parses a strict `YYYY-MM-DD` local calendar date string into midnight local
/// [DateTime]. Throws [FormatException] for malformed or impossible dates.
DateTime parseLocalDate(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) {
    throw FormatException('Invalid local date format: $value');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > daysInMonth(year, month)) {
    throw FormatException('Invalid calendar date: $value');
  }
  return DateTime(year, month, day);
}

void _checkAnchor(int anchor) {
  if (anchor < 1 || anchor > 31) {
    throw ArgumentError.value(anchor, 'anchor', 'Must be between 1 and 31.');
  }
}

/// Returns the inclusive local start date of the budget cycle containing [day].
///
/// Follows `RULE-008`: always clamps from the original [anchor] day (`1..31`)
/// using local calendar dates, never fixed 24-hour epoch offsets.
DateTime cycleStart(DateTime day, int anchor) {
  _checkAnchor(anchor);
  final currentCandidate = math.min(anchor, daysInMonth(day.year, day.month));
  if (day.day >= currentCandidate) {
    return DateTime(day.year, day.month, currentCandidate);
  }
  final prevYear = day.month == 1 ? day.year - 1 : day.year;
  final prevMonth = day.month == 1 ? 12 : day.month - 1;
  final prevDay = math.min(anchor, daysInMonth(prevYear, prevMonth));
  return DateTime(prevYear, prevMonth, prevDay);
}

/// Shifts a cycle [start] date by [offset] months, clamping from [anchor].
///
/// Follows `RULE-008`: always recomputes from original [anchor] rather than
/// from a previously clamped day (e.g. `2024-02-29` + 1 with anchor `31` gives
/// `2024-03-31`, not `2024-03-29`).
DateTime shiftCycle(DateTime start, int anchor, int offset) {
  _checkAnchor(anchor);
  final totalMonths = start.year * 12 + (start.month - 1) + offset;
  final monthZeroBased = ((totalMonths % 12) + 12) % 12;
  final year = (totalMonths - monthZeroBased) ~/ 12;
  final month = monthZeroBased + 1;
  final day = math.min(anchor, daysInMonth(year, month));
  return DateTime(year, month, day);
}

/// Immutable budget utilization projection using exact integer rules (`RULE-009`).
class BudgetStatus {
  const BudgetStatus(this.spent, this.limit);

  /// Cycle spending in integer minor units (paise).
  final int spent;

  /// Cycle spending limit in integer minor units (paise). `0` means no limit.
  final int limit;

  /// Half-up rounded utilization percentage, or `null` when [limit] is `<= 0`.
  int? get percent {
    if (limit <= 0) return null;
    final clampedSpent = spent < 0 ? 0 : spent;
    // Use BigInt only when direct integer multiplication could overflow int64.
    if (clampedSpent <= _maxInt64 ~/ 100 - 1) {
      final numerator = clampedSpent * 100 + limit ~/ 2;
      if (numerator >= 0) {
        return numerator ~/ limit;
      }
    }
    final s = BigInt.from(clampedSpent);
    final l = BigInt.from(limit);
    return ((s * BigInt.from(100) + (l ~/ BigInt.two)) ~/ l).toInt();
  }

  /// Status band evaluated on exact integer minor units (never rounded `%`).
  String get label {
    if (limit <= 0) return 'No Limit Set';
    if (spent >= limit) return 'Over Budget';
    if (spent > 0) {
      final nearing =
          spent <= _maxInt64 ~/ 100 &&
              limit <= _maxInt64 ~/ budgetWarningPercent
          ? spent * 100 >= limit * budgetWarningPercent
          : BigInt.from(spent) * BigInt.from(100) >=
                BigInt.from(limit) * BigInt.from(budgetWarningPercent);
      if (nearing) return 'Nearing Limit';
    }
    return 'On Track';
  }

  /// Signed remaining amount (`limit - spent`). Negative means overspent.
  int get left => limit - spent;

  /// Display-only progress fraction clamped to `[0.0, 1.0]`.
  double get fraction {
    if (limit <= 0) return 0.0;
    return (spent / limit).clamp(0.0, 1.0);
  }
}

/// Immutable account record.
class Account {
  const Account({
    required this.id,
    required this.name,
    required this.kind,
    this.archived = false,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final String kind;
  final bool archived;
  final bool isDefault;
}

/// Immutable category record.
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.kind,
    required this.icon,
    this.archived = false,
    this.system = false,
  });

  final String id;
  final String name;
  final String kind;
  final String icon;
  final bool archived;
  final bool system;
}

/// Immutable category allocation line (always positive amount in minor units).
class Line {
  const Line(this.categoryId, this.amount, [this.note = '']);

  final String categoryId;
  final int amount;
  final String note;
}

/// Immutable posted ledger entry.
///
/// [amount] is strictly positive for `purchase`, `income`, and `transfer`,
/// and signed non-zero for `correction` and `opening`.
class Entry {
  Entry({
    required this.id,
    required this.kind,
    required this.date,
    required this.accountId,
    required this.amount,
    this.toId,
    List<Line> lines = const [],
    this.merchant = '',
    this.note = '',
    this.method = '',
  }) : lines = List.unmodifiable(lines);

  final String id;
  final String kind;
  final DateTime date;
  final String accountId;
  final int amount;
  final String? toId;
  final List<Line> lines;
  final String merchant;
  final String note;
  final String method;
}

/// Validates V1.0 accounting invariants for [entry] (`RULE-002`–`RULE-005`, `RULE-011`).
///
/// Throws [ArgumentError] on any invariant violation.
void validateEntry(Entry entry) {
  if (entry.id.trim().isEmpty) {
    throw ArgumentError.value(entry.id, 'id', 'Entry id must not be empty.');
  }
  if (entry.accountId.trim().isEmpty) {
    throw ArgumentError.value(
      entry.accountId,
      'accountId',
      'Account id must not be empty.',
    );
  }
  if (!validEventKinds.contains(entry.kind)) {
    throw ArgumentError.value(
      entry.kind,
      'kind',
      'Unsupported V1.0 event kind: ${entry.kind}.',
    );
  }

  switch (entry.kind) {
    case 'purchase':
    case 'income':
      if (entry.amount <= 0) {
        throw ArgumentError.value(
          entry.amount,
          'amount',
          '${entry.kind} amount must be positive.',
        );
      }
      if (entry.toId != null) {
        throw ArgumentError.value(
          entry.toId,
          'toId',
          '${entry.kind} must not specify a destination account.',
        );
      }
      if (entry.lines.isEmpty) {
        throw ArgumentError.value(
          entry.lines,
          'lines',
          '${entry.kind} requires at least one allocation line.',
        );
      }
      for (final line in entry.lines) {
        if (line.categoryId.trim().isEmpty) {
          throw ArgumentError.value(
            line.categoryId,
            'categoryId',
            'Allocation categoryId must not be empty.',
          );
        }
        if (line.amount <= 0) {
          throw ArgumentError.value(
            line.amount,
            'line.amount',
            'Allocation amount must be strictly positive.',
          );
        }
      }
      final diff = remaining(entry.amount, entry.lines.map((l) => l.amount));
      if (diff != 0) {
        throw ArgumentError(
          'Unbalanced ${entry.kind} split: remaining=$diff minor units.',
        );
      }
    case 'transfer':
      if (entry.amount <= 0) {
        throw ArgumentError.value(
          entry.amount,
          'amount',
          'Transfer amount must be positive.',
        );
      }
      if (entry.toId == null || entry.toId!.trim().isEmpty) {
        throw ArgumentError.value(
          entry.toId,
          'toId',
          'Transfer requires a destination account.',
        );
      }
      if (entry.toId == entry.accountId) {
        throw ArgumentError.value(
          entry.toId,
          'toId',
          'Transfer destination must differ from source account.',
        );
      }
      if (entry.lines.isNotEmpty) {
        throw ArgumentError.value(
          entry.lines,
          'lines',
          'Transfer must have zero allocation lines.',
        );
      }
    case 'opening':
    case 'correction':
      if (entry.amount == 0) {
        throw ArgumentError.value(
          entry.amount,
          'amount',
          '${entry.kind} amount must be non-zero.',
        );
      }
      if (entry.toId != null) {
        throw ArgumentError.value(
          entry.toId,
          'toId',
          '${entry.kind} must not specify a destination account.',
        );
      }
      if (entry.lines.isNotEmpty) {
        throw ArgumentError.value(
          entry.lines,
          'lines',
          '${entry.kind} must have zero allocation lines.',
        );
      }
  }
}

/// Immutable snapshot of a posted V1.0 ledger.
class Ledger {
  Ledger({
    this.anchor = 1,
    List<Account> accounts = const [],
    List<Category> categories = const [],
    List<Entry> entries = const [],
    Map<String, String> prefs = const {},
    Map<String, int> cycleLimits = const {},
    Map<String, Map<String, int>> categoryCaps = const {},
  }) : accounts = List.unmodifiable(accounts),
       categories = List.unmodifiable(categories),
       entries = List.unmodifiable(entries),
       prefs = Map.unmodifiable(prefs),
       _cycleLimits = Map.unmodifiable(cycleLimits),
       _categoryCaps = Map.unmodifiable({
         for (final item in categoryCaps.entries)
           item.key: Map<String, int>.unmodifiable(item.value),
       });

  /// Original budget cycle anchor day (`1..31`).
  final int anchor;

  /// All accounts (active and archived).
  final List<Account> accounts;

  /// All categories (active and archived).
  final List<Category> categories;

  /// Posted entries ordered newest first.
  final List<Entry> entries;

  /// Non-sensitive key/value preferences.
  final Map<String, String> prefs;

  final Map<String, int> _cycleLimits;
  final Map<String, Map<String, int>> _categoryCaps;

  late final Map<String, int> _balances = _computeBalances();
  late final int _owned = _computeOwned();
  late final Map<String, String> _categoryNames = {
    for (final c in categories) c.id: c.name,
  };
  late final Map<String, String> _accountNames = {
    for (final a in accounts) a.id: a.name,
  };

  Map<String, int> _computeBalances() {
    final map = <String, int>{};
    for (final entry in entries) {
      switch (entry.kind) {
        case 'opening':
        case 'correction':
        case 'income':
          map[entry.accountId] = (map[entry.accountId] ?? 0) + entry.amount;
        case 'purchase':
          map[entry.accountId] = (map[entry.accountId] ?? 0) - entry.amount;
        case 'transfer':
          map[entry.accountId] = (map[entry.accountId] ?? 0) - entry.amount;
          final toId = entry.toId;
          if (toId != null) {
            map[toId] = (map[toId] ?? 0) + entry.amount;
          }
      }
    }
    return map;
  }

  int _computeOwned() {
    var total = 0;
    for (final account in accounts) {
      total += _balances[account.id] ?? 0;
    }
    return total;
  }

  /// O(1) lookup for a category display name.
  String categoryNameOrDefault(String id) =>
      _categoryNames[id] ?? 'Uncategorized';

  /// O(1) lookup for an account display name.
  String accountNameOrDefault(String id) => _accountNames[id] ?? 'Account';

  /// Derives the posted balance of [accountId] from entries (`RULE-004`).
  int balance(String accountId) => _balances[accountId] ?? 0;

  /// Total owned balance across all accounts, including archived (`RULE-004`).
  int get owned => _owned;

  /// Returns the cycle total limit when [categoryId] is `null`, or that
  /// category's cap for the cycle starting at [start]. Returns `0` if unset.
  int limit(DateTime start, [String? categoryId]) {
    final key = localDateKey(start);
    if (categoryId == null) {
      return _cycleLimits[key] ?? 0;
    }
    return _categoryCaps[key]?[categoryId] ?? 0;
  }
}
