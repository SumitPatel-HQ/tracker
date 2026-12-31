/// Pure-Dart V1.0 Insights chart projections.
///
/// Zero Flutter or Drift imports. All monetary amounts are exact 64-bit integer
/// minor units (paise for INR) per `docs/FINANCIAL_LOGIC.md`.
library;

import 'ledger.dart';
import 'report.dart';

/// Display mode for trend charts (daily and multi-cycle).
enum TrendMode { perPeriod, cumulative }

/// Chart representation for the multi-cycle trend series.
enum CycleChartStyle { line, bars }

const int _maxInt64 = 9223372036854775807;

const List<String> _monthNames = <String>[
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

/// Half-up rounded integer percentage `(part / total) * 100`.
///
/// Returns `0` when [total] is `<= 0` or [part] is `<= 0`. Uses [BigInt] only
/// when direct integer arithmetic could overflow 64-bit signed integers.
int percentShare(int part, int total) {
  if (total <= 0 || part <= 0) return 0;
  if (part <= _maxInt64 ~/ 100 - 1) {
    final numerator = part * 100 + total ~/ 2;
    if (numerator >= 0) return numerator ~/ total;
  }
  final p = BigInt.from(part);
  final t = BigInt.from(total);
  return ((p * BigInt.from(100) + (t ~/ BigInt.two)) ~/ t).toInt();
}

/// Short human-readable cycle label, e.g. `1 Jun` or `Jun 26`.
String cycleShortLabel(Period period) {
  if (period.start.day == 1 && period.end.day == 1) {
    return _monthNames[period.start.month - 1];
  }
  return '${period.start.day} ${_monthNames[period.start.month - 1]}';
}

/// Month label such as `Jun 2026`.
String monthYearLabel(int year, int month) =>
    '${_monthNames[month - 1]} $year';

/// Immutable projection of daily spending, income, and cumulative running net.
class DailyTrendProjection {
  DailyTrendProjection._({
    required this.period,
    required this.days,
    required this.spent,
    required this.income,
    required this.cumulativeNet,
    required this.totalSpent,
    required this.totalIncome,
    required this.peakSpent,
    required this.maxPerPeriod,
    required this.minCumulative,
    required this.maxCumulative,
    required this.expenseByCategory,
    required this.incomeByCategory,
  });

  final Period period;
  final List<DateTime> days;
  final List<int> spent;
  final List<int> income;
  final List<int> cumulativeNet;
  final int totalSpent;
  final int totalIncome;
  final int peakSpent;
  final int maxPerPeriod;
  final int minCumulative;
  final int maxCumulative;
  final Map<String, int> expenseByCategory;
  final Map<String, int> incomeByCategory;

  int get totalNet => totalIncome - totalSpent;
  bool get hasData => totalSpent > 0 || totalIncome > 0;

  factory DailyTrendProjection.build(
    Ledger book,
    Period period,
    DateTime today, {
    String? account,
  }) {
    final normalizedToday = dateOnly(today);
    final days = <DateTime>[
      for (
        var d = dateOnly(period.start);
        d.isBefore(period.end) && !d.isAfter(normalizedToday);
        d = tomorrow(d)
      )
        d,
    ];
    final indexByDay = <DateTime, int>{
      for (final (i, d) in days.indexed) d: i,
    };
    final spent = List<int>.filled(days.length, 0);
    final income = List<int>.filled(days.length, 0);
    final expenseCats = <String, int>{};
    final incomeCats = <String, int>{};
    var totalSpent = 0;
    var totalIncome = 0;

    for (final e in book.search(period: period, account: account)) {
      final d = dateOnly(e.date);
      final idx = indexByDay[d];
      if (idx == null) continue;

      if (e.kind == 'purchase') {
        for (final l in e.lines) {
          spent[idx] += l.amount;
          totalSpent += l.amount;
          expenseCats.update(
            l.categoryId,
            (x) => x + l.amount,
            ifAbsent: () => l.amount,
          );
        }
      } else if (e.kind == 'income') {
        for (final l in e.lines) {
          income[idx] += l.amount;
          totalIncome += l.amount;
          incomeCats.update(
            l.categoryId,
            (x) => x + l.amount,
            ifAbsent: () => l.amount,
          );
        }
      }
    }

    var running = 0;
    var peakSpent = 0;
    var maxPerPeriod = 0;
    var minCum = 0;
    var maxCum = 0;
    final cumulative = List<int>.filled(days.length, 0);
    for (var i = 0; i < days.length; i++) {
      final s = spent[i];
      final inc = income[i];
      if (s > peakSpent) peakSpent = s;
      if (s > maxPerPeriod) maxPerPeriod = s;
      if (inc > maxPerPeriod) maxPerPeriod = inc;
      running += inc - s;
      cumulative[i] = running;
      if (running < minCum) minCum = running;
      if (running > maxCum) maxCum = running;
    }

    return DailyTrendProjection._(
      period: period,
      days: List.unmodifiable(days),
      spent: List.unmodifiable(spent),
      income: List.unmodifiable(income),
      cumulativeNet: List.unmodifiable(cumulative),
      totalSpent: totalSpent,
      totalIncome: totalIncome,
      peakSpent: peakSpent,
      maxPerPeriod: maxPerPeriod,
      minCumulative: minCum,
      maxCumulative: maxCum,
      expenseByCategory: Map.unmodifiable(expenseCats),
      incomeByCategory: Map.unmodifiable(incomeCats),
    );
  }
}

/// One budget cycle point in a multi-cycle trend series.
class CyclePoint {
  const CyclePoint({
    required this.period,
    required this.spent,
    required this.income,
    required this.cumulativeNet,
  });

  final Period period;
  final int spent;
  final int income;
  final int cumulativeNet;

  int get net => income - spent;
  String get shortLabel => cycleShortLabel(period);
}

/// Immutable projection of per-cycle totals over [cycleCount] recent cycles.
class CycleSeries {
  CycleSeries._({
    required this.points,
    required this.totalSpent,
    required this.totalIncome,
    required this.maxPerPeriod,
    required this.minCumulative,
    required this.maxCumulative,
  });

  /// Ordered oldest → newest.
  final List<CyclePoint> points;
  final int totalSpent;
  final int totalIncome;
  final int maxPerPeriod;
  final int minCumulative;
  final int maxCumulative;

  int get totalNet => totalIncome - totalSpent;
  bool get hasData => totalSpent > 0 || totalIncome > 0;

  factory CycleSeries.build(
    Ledger book,
    DateTime today, {
    int cycleCount = 6,
    String? account,
  }) {
    final count = cycleCount < 1 ? 1 : cycleCount;
    final normalizedToday = dateOnly(today);
    final periods = <Period>[
      for (var offset = -(count - 1); offset <= 0; offset++)
        book.cycle(normalizedToday, offset),
    ];

    final spentList = List<int>.filled(count, 0);
    final incomeList = List<int>.filled(count, 0);
    final fullRange = (start: periods.first.start, end: periods.last.end);

    for (final e in book.search(period: fullRange, account: account)) {
      if (e.kind != 'purchase' && e.kind != 'income') continue;
      final d = dateOnly(e.date);
      if (d.isAfter(normalizedToday)) continue;
      final idx = periods.indexWhere(
        (p) => !d.isBefore(p.start) && d.isBefore(p.end),
      );
      if (idx == -1) continue;
      final sum = e.lines.fold<int>(0, (a, l) => a + l.amount);
      if (e.kind == 'purchase') {
        spentList[idx] += sum;
      } else {
        incomeList[idx] += sum;
      }
    }

    var running = 0;
    var totalSpent = 0;
    var totalIncome = 0;
    var maxPerPeriod = 0;
    var minCum = 0;
    var maxCum = 0;
    final points = <CyclePoint>[];

    for (var i = 0; i < count; i++) {
      final s = spentList[i];
      final inc = incomeList[i];
      totalSpent += s;
      totalIncome += inc;
      if (s > maxPerPeriod) maxPerPeriod = s;
      if (inc > maxPerPeriod) maxPerPeriod = inc;
      running += inc - s;
      if (running < minCum) minCum = running;
      if (running > maxCum) maxCum = running;
      points.add(
        CyclePoint(
          period: periods[i],
          spent: s,
          income: inc,
          cumulativeNet: running,
        ),
      );
    }

    return CycleSeries._(
      points: List.unmodifiable(points),
      totalSpent: totalSpent,
      totalIncome: totalIncome,
      maxPerPeriod: maxPerPeriod,
      minCumulative: minCum,
      maxCumulative: maxCum,
    );
  }
}

/// One calendar day cell in a spending heatmap.
class HeatmapDay {
  const HeatmapDay({
    required this.date,
    required this.spent,
    required this.intensity,
    required this.isFuture,
  });

  final DateTime date;
  final int spent;

  /// Discrete intensity band `0..4`. `0` means zero spend (or future day).
  final int intensity;
  final bool isFuture;
}

/// One month section in a spending heatmap.
class HeatmapMonth {
  HeatmapMonth._({
    required this.year,
    required this.month,
    required this.label,
    required this.firstWeekdayOffset,
    required this.days,
    required this.totalSpent,
  });

  final int year;
  final int month;
  final String label;

  /// Leading blank cells before day 1 (`0` = Monday .. `6` = Sunday).
  final int firstWeekdayOffset;
  final List<HeatmapDay> days;
  final int totalSpent;
}

/// Immutable projection of daily spending intensity grouped by month.
class HeatmapSeries {
  HeatmapSeries._({required this.months, required this.maxDailySpent});

  /// Ordered newest month → oldest month.
  final List<HeatmapMonth> months;
  final int maxDailySpent;

  bool get hasData => maxDailySpent > 0;

  static int _intensityBand(int spent, int maxSpent) {
    if (spent <= 0 || maxSpent <= 0) return 0;
    // Use integer quartile bands: 1..25%, 26..50%, 51..75%, 76..100%.
    final pct = percentShare(spent, maxSpent);
    if (pct <= 25) return 1;
    if (pct <= 50) return 2;
    if (pct <= 75) return 3;
    return 4;
  }

  factory HeatmapSeries.build(
    Ledger book,
    DateTime today, {
    int monthCount = 3,
    String? account,
  }) {
    final count = monthCount < 1 ? 1 : monthCount;
    final normalizedToday = dateOnly(today);

    final specs = <({int year, int month, DateTime start, DateTime end})>[];
    for (var i = 0; i < count; i++) {
      final totalMonths =
          normalizedToday.year * 12 + (normalizedToday.month - 1) - i;
      final monthZeroBased = ((totalMonths % 12) + 12) % 12;
      final year = (totalMonths - monthZeroBased) ~/ 12;
      final month = monthZeroBased + 1;
      final start = DateTime(year, month, 1);
      final end = DateTime(year, month + 1, 1);
      specs.add((year: year, month: month, start: start, end: end));
    }

    final range = (start: specs.last.start, end: specs.first.end);
    final byDay = <DateTime, int>{};
    var maxDaily = 0;

    for (final e in book.search(
      period: range,
      account: account,
      kind: 'purchase',
    )) {
      final d = dateOnly(e.date);
      if (d.isAfter(normalizedToday)) continue;
      final sum = e.lines.fold<int>(0, (a, l) => a + l.amount);
      final next = (byDay[d] ?? 0) + sum;
      byDay[d] = next;
      if (next > maxDaily) maxDaily = next;
    }

    final months = <HeatmapMonth>[];
    for (final spec in specs) {
      final countDays = daysInMonth(spec.year, spec.month);
      var monthTotal = 0;
      final days = <HeatmapDay>[];
      for (var dayNum = 1; dayNum <= countDays; dayNum++) {
        final d = DateTime(spec.year, spec.month, dayNum);
        final isFuture = d.isAfter(normalizedToday);
        final spent = isFuture ? 0 : (byDay[d] ?? 0);
        monthTotal += spent;
        days.add(
          HeatmapDay(
            date: d,
            spent: spent,
            intensity: isFuture ? 0 : _intensityBand(spent, maxDaily),
            isFuture: isFuture,
          ),
        );
      }
      months.add(
        HeatmapMonth._(
          year: spec.year,
          month: spec.month,
          label: monthYearLabel(spec.year, spec.month),
          firstWeekdayOffset: spec.start.weekday - DateTime.monday,
          days: List.unmodifiable(days),
          totalSpent: monthTotal,
        ),
      );
    }

    return HeatmapSeries._(
      months: List.unmodifiable(months),
      maxDailySpent: maxDaily,
    );
  }
}

/// One slice in an interactive expense or income category ring.
class CategoryRingSlice {
  const CategoryRingSlice({
    required this.ids,
    required this.label,
    required this.value,
    required this.percent,
  });

  final Set<String> ids;
  final String label;
  final int value;
  final int percent;
}

/// Immutable category ring projection with exact percentages and `Other` bucket.
class CategoryRingData {
  CategoryRingData._({
    required this.kind,
    required this.total,
    required this.slices,
  });

  final String kind;
  final int total;
  final List<CategoryRingSlice> slices;

  bool get isEmpty => slices.isEmpty || total <= 0;

  factory CategoryRingData.fromTotals(
    Ledger book,
    Map<String, int> totals, {
    required String kind,
  }) {
    final positive = totals.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = positive.fold<int>(0, (sum, e) => sum + e.value);
    if (total <= 0) {
      return CategoryRingData._(kind: kind, total: 0, slices: const []);
    }

    final threshold = (total - 1) ~/ 25;
    final slices = <CategoryRingSlice>[];
    final other = <String>{};
    var rest = 0;

    for (final row in positive) {
      if (slices.length >= 5 || row.value <= threshold) {
        other.add(row.key);
        rest += row.value;
      } else {
        slices.add(
          CategoryRingSlice(
            ids: Set.unmodifiable({row.key}),
            label: book.categoryName(row.key),
            value: row.value,
            percent: percentShare(row.value, total),
          ),
        );
      }
    }

    if (rest > 0) {
      slices.add(
        CategoryRingSlice(
          ids: Set.unmodifiable(other),
          label: 'Other',
          value: rest,
          percent: percentShare(rest, total),
        ),
      );
    }

    return CategoryRingData._(
      kind: kind,
      total: total,
      slices: List.unmodifiable(slices),
    );
  }
}
