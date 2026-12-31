/// Pure-Dart domain projections for Budget pace and cycle overlay charts.
///
/// Zero Flutter, Drift, or `fl_chart` imports. All monetary calculations use
/// exact integer minor units (`int` paise for INR).
library;

import 'dart:math' as math;

import 'ledger.dart';
import 'report.dart';

/// Opacity steps for overlaid cycles, keyed by distance from the current cycle
/// (`0` = current, `1` = previous, `2` = two cycles ago, etc.).
const List<double> _cycleOpacities = <double>[1.0, 0.52, 0.34, 0.20];

/// Default number of historical cycles drawn behind the current cycle.
const int defaultPastCycleCount = 3;

/// Calm minimum Y-axis floor (₹100.00) in minor units for empty/zero charts.
const int _calmChartFloor = 10000;

/// Single day point along a cumulative budget cycle curve.
class PaceDay {
  const PaceDay({
    required this.date,
    required this.dayIndex,
    required this.cumulativeSpent,
    this.paceTarget,
  });

  /// Local calendar date (midnight).
  final DateTime date;

  /// Zero-based day offset from the inclusive start of the cycle.
  final int dayIndex;

  /// Cumulative purchase spending in integer minor units through [date].
  final int cumulativeSpent;

  /// Linear pace-to-limit target in integer minor units at [dayIndex], or `null`
  /// when no limit is configured.
  final int? paceTarget;
}

/// Pure-Dart projection for a single cycle's cumulative spend against its limit
/// and linear pace-to-limit reference line.
class BudgetPaceProjection {
  BudgetPaceProjection._({
    required this.period,
    required this.today,
    required this.categoryId,
    required this.accountId,
    required this.limit,
    required this.cycleDayCount,
    required this.todayIndex,
    required this.spent,
    required this.paceTargetAtLastDay,
    required this.paceDelta,
    required List<PaceDay> days,
    required this.maxAmount,
  }) : days = List.unmodifiable(days);

  /// Inclusive-start, exclusive-end cycle period.
  final Period period;

  /// Local calendar date treated as "today".
  final DateTime today;

  /// Optional category filter (`null` means total budget).
  final String? categoryId;

  /// Optional account filter (`null` means all accounts).
  final String? accountId;

  /// Cycle spending limit in integer minor units (`0` means no limit set).
  final int limit;

  /// Total number of calendar days in [period].
  final int cycleDayCount;

  /// Zero-based index of [today] within [period], or `null` if [today] lies
  /// outside [period].
  final int? todayIndex;

  /// Cumulative spending through the last plotted day in integer minor units.
  final int spent;

  /// Expected cumulative spend on the last plotted day, or `null` when
  /// [hasLimit] is false or [days] is empty.
  final int? paceTargetAtLastDay;

  /// `spent - paceTargetAtLastDay` in integer minor units. Positive means ahead
  /// of pace (spending faster than linear target); negative means behind pace.
  final int? paceDelta;

  /// Elapsed days within [period] with cumulative spend and optional pace target.
  final List<PaceDay> days;

  /// Calm upper Y-axis bound in integer minor units.
  final int maxAmount;

  /// Whether a positive budget limit or category cap is configured.
  bool get hasLimit => limit > 0;

  /// Start-to-end coordinates of the linear pace line (`null` when no limit).
  ({int startDayIndex, int startAmount, int endDayIndex, int endAmount})?
  get paceLineEndpoints {
    if (!hasLimit) return null;
    final lastIndex = cycleDayCount > 0 ? cycleDayCount - 1 : 0;
    return (
      startDayIndex: 0,
      startAmount: 0,
      endDayIndex: lastIndex,
      endAmount: limit,
    );
  }

  /// Plain-language pace position suitable for summaries and screen readers
  /// (never contains monetary figures).
  String get pacePositionLabel {
    if (!hasLimit) return 'no limit set';
    final delta = paceDelta;
    if (delta == null) return 'cycle has not started';
    if (delta > 0) return 'ahead of pace';
    if (delta < 0) return 'behind pace';
    return 'on pace';
  }

  /// Builds a [BudgetPaceProjection] from [book] for [period].
  factory BudgetPaceProjection.fromLedger(
    Ledger book,
    Period period,
    DateTime today, {
    String? categoryId,
    String? accountId,
    int? limitOverride,
  }) {
    final normalizedToday = dateOnly(today);
    final limit = limitOverride ?? book.limit(period.start, categoryId);
    final cycleDays = _enumerateCycleDays(period);
    final cycleDayCount = cycleDays.length;
    final dailySums = _sumDailyPurchases(
      book,
      period,
      categoryId: categoryId,
      accountId: accountId,
    );

    int? todayIndex;
    final days = <PaceDay>[];
    var running = 0;

    for (var i = 0; i < cycleDays.length; i++) {
      final d = cycleDays[i];
      if (d == normalizedToday) {
        todayIndex = i;
      }
      if (d.isAfter(normalizedToday)) {
        break;
      }
      running += dailySums[d] ?? 0;
      days.add(
        PaceDay(
          date: d,
          dayIndex: i,
          cumulativeSpent: running,
          paceTarget: limit > 0 ? linearPaceTarget(limit, i, cycleDayCount) : null,
        ),
      );
    }

    final spent = days.isEmpty ? 0 : days.last.cumulativeSpent;
    final lastPace = days.isEmpty ? null : days.last.paceTarget;
    final paceDelta = lastPace == null ? null : spent - lastPace;

    final rawMax = math.max(limit, spent);
    final maxAmount = _paddedMax(rawMax);

    return BudgetPaceProjection._(
      period: period,
      today: normalizedToday,
      categoryId: categoryId,
      accountId: accountId,
      limit: limit,
      cycleDayCount: cycleDayCount,
      todayIndex: todayIndex,
      spent: spent,
      paceTargetAtLastDay: lastPace,
      paceDelta: paceDelta,
      days: days,
      maxAmount: maxAmount,
    );
  }
}

/// Cumulative spend curve for a single cycle inside a [BudgetOverlayProjection].
class CycleCurve {
  CycleCurve._({
    required this.period,
    required this.cycleOffset,
    required this.opacity,
    required this.totalSpent,
    required this.cycleDayCount,
    required List<PaceDay> days,
  }) : days = List.unmodifiable(days);

  /// Inclusive-start, exclusive-end cycle period.
  final Period period;

  /// Relative offset from the viewed cycle (`0` = viewed/current, `-1` = prev).
  final int cycleOffset;

  /// True for the viewed/current cycle curve.
  bool get isCurrent => cycleOffset == 0;

  /// Visual stroke opacity in `(0.0, 1.0]` (`1.0` for current, lower for older).
  final double opacity;

  /// Total spending accumulated in the plotted portion of this cycle.
  final int totalSpent;

  /// Total number of calendar days in [period].
  final int cycleDayCount;

  /// Cumulative spend points ordered by [PaceDay.dayIndex].
  final List<PaceDay> days;
}

/// Pure-Dart projection overlaying the current cycle's cumulative spend curve
/// on top of faded past-cycle curves for pace comparison.
class BudgetOverlayProjection {
  BudgetOverlayProjection._({
    required this.categoryId,
    required this.accountId,
    required this.limit,
    required this.maxDayCount,
    required this.maxAmount,
    required List<CycleCurve> curves,
  }) : curves = List.unmodifiable(curves);

  /// Optional category filter (`null` means total budget).
  final String? categoryId;

  /// Optional account filter (`null` means all accounts).
  final String? accountId;

  /// Limit for the viewed/current cycle in integer minor units (`0` if unset).
  final int limit;

  /// Maximum cycle length in days across all included [curves].
  final int maxDayCount;

  /// Calm upper Y-axis bound in integer minor units.
  final int maxAmount;

  /// Curves ordered oldest-first so the current cycle renders on top.
  final List<CycleCurve> curves;

  /// Whether the viewed/current cycle has a positive limit/cap.
  bool get hasLimit => limit > 0;

  /// The emphasized current-cycle curve, if present.
  CycleCurve? get currentCurve {
    for (final curve in curves) {
      if (curve.isCurrent) return curve;
    }
    return null;
  }

  /// Plain-language comparison summary suitable for screen readers
  /// (never contains monetary figures).
  String get comparisonSummaryLabel {
    final current = currentCurve;
    if (current == null || current.days.isEmpty) {
      return 'no current cycle spending yet';
    }
    final pastCurves = curves.where((c) => !c.isCurrent).toList();
    if (pastCurves.isEmpty) {
      return 'no previous cycles to compare';
    }
    final dayIdx = current.days.last.dayIndex;
    var comparableSum = BigInt.zero;
    var comparableCount = 0;
    for (final past in pastCurves) {
      if (past.days.isEmpty) continue;
      final sampleIdx = math.min(dayIdx, past.days.length - 1);
      comparableSum += BigInt.from(past.days[sampleIdx].cumulativeSpent);
      comparableCount++;
    }
    if (comparableCount == 0) {
      return 'no previous cycle activity to compare';
    }
    final avg =
        (comparableSum + BigInt.from(comparableCount) ~/ BigInt.two) ~/
        BigInt.from(comparableCount);
    final curr = BigInt.from(current.totalSpent);
    if (curr > avg) return 'ahead of recent cycle pace';
    if (curr < avg) return 'behind recent cycle pace';
    return 'matching recent cycle pace';
  }

  /// Builds a [BudgetOverlayProjection] centered on [period] with up to
  /// [pastCycleCount] preceding cycles.
  factory BudgetOverlayProjection.fromLedger(
    Ledger book,
    Period period,
    DateTime today, {
    String? categoryId,
    String? accountId,
    int pastCycleCount = defaultPastCycleCount,
    int? limitOverride,
  }) {
    final normalizedToday = dateOnly(today);
    final limit = limitOverride ?? book.limit(period.start, categoryId);
    final clampedPast = math.max(0, pastCycleCount);
    final curves = <CycleCurve>[];
    var maxDayCount = 1;
    var rawMax = limit;

    // Build oldest-first so the current cycle (offset 0) draws on top.
    for (var offset = -clampedPast; offset <= 0; offset++) {
      final cyclePeriod = offset == 0
          ? period
          : (
              start: shiftCycle(period.start, book.anchor, offset),
              end: shiftCycle(period.start, book.anchor, offset + 1),
            );
      final cycleDays = _enumerateCycleDays(cyclePeriod);
      if (cycleDays.length > maxDayCount) {
        maxDayCount = cycleDays.length;
      }
      final dailySums = _sumDailyPurchases(
        book,
        cyclePeriod,
        categoryId: categoryId,
        accountId: accountId,
      );

      final isCurrent = offset == 0;
      final points = <PaceDay>[];
      var running = 0;
      for (var i = 0; i < cycleDays.length; i++) {
        final d = cycleDays[i];
        if (isCurrent && d.isAfter(normalizedToday)) {
          break;
        }
        running += dailySums[d] ?? 0;
        points.add(
          PaceDay(date: d, dayIndex: i, cumulativeSpent: running),
        );
      }

      if (running > rawMax) rawMax = running;
      final distance = -offset;
      final opacity = distance < _cycleOpacities.length
          ? _cycleOpacities[distance]
          : 0.15;

      curves.add(
        CycleCurve._(
          period: cyclePeriod,
          cycleOffset: offset,
          opacity: opacity,
          totalSpent: running,
          cycleDayCount: cycleDays.length,
          days: points,
        ),
      );
    }

    return BudgetOverlayProjection._(
      categoryId: categoryId,
      accountId: accountId,
      limit: limit,
      maxDayCount: maxDayCount,
      maxAmount: _paddedMax(rawMax),
      curves: curves,
    );
  }
}

/// Computes the exact integer half-up linear pace-to-limit value at [dayIndex]
/// for a cycle of length [cycleDayCount] (`0` at index `0`, [limit] at end).
int linearPaceTarget(int limit, int dayIndex, int cycleDayCount) {
  if (limit <= 0) return 0;
  if (cycleDayCount <= 1) return limit;
  final span = cycleDayCount - 1;
  final clampedIndex = dayIndex.clamp(0, span);
  final num =
      BigInt.from(limit) * BigInt.from(clampedIndex) +
      (BigInt.from(span) ~/ BigInt.two);
  return (num ~/ BigInt.from(span)).toInt();
}

List<DateTime> _enumerateCycleDays(Period period) {
  final start = dateOnly(period.start);
  final end = dateOnly(period.end);
  final result = <DateTime>[];
  for (var d = start; d.isBefore(end); d = tomorrow(d)) {
    result.add(d);
  }
  return result;
}

Map<DateTime, int> _sumDailyPurchases(
  Ledger book,
  Period period, {
  String? categoryId,
  String? accountId,
}) {
  final sums = <DateTime, int>{};
  final ids = categoryId == null ? const <String>{} : <String>{categoryId};
  for (final e in book.search(
    period: period,
    account: accountId,
    kind: 'purchase',
    ids: ids,
  )) {
    final day = dateOnly(e.date);
    final amount = e.matched(ids);
    if (amount > 0) {
      sums[day] = (sums[day] ?? 0) + amount;
    }
  }
  return sums;
}

int _paddedMax(int rawMax) {
  if (rawMax <= 0) return _calmChartFloor;
  // Add 15% headroom using exact integer math.
  final padded =
      (BigInt.from(rawMax) * BigInt.from(115) + BigInt.from(50)) ~/
      BigInt.from(100);
  return math.max(padded.toInt(), _calmChartFloor);
}
