import 'package:fl_chart/fl_chart.dart';
import '../domain/budget_charts.dart';
import 'activity.dart';
import 'calendar_format_settings.dart';
import 'common.dart';

/// Builds a compact category ID filter set (`empty` for total budget).
Set<String> _categoryIds(String? categoryId) =>
    categoryId == null ? const <String>{} : <String>{categoryId};

/// Compact semantic status badge combining color + icon + label.
Widget _statusPill(
  BuildContext context, {
  required String label,
  required Color color,
  required IconData icon,
}) => Row(
  mainAxisSize: MainAxisSize.min,
  spacing: 6,
  children: [
    Icon(icon, color: color, size: 18),
    Flexible(
      child: Text(
        label,
        style: context.type.labelMedium?.copyWith(color: color),
      ),
    ),
  ],
);

/// Legend swatch item that wraps cleanly at narrow widths and 2.0x text scale.
Widget _legendItem(
  BuildContext context, {
  required Color color,
  required String label,
  bool dashed = false,
  double height = 3,
}) => Row(
  mainAxisSize: MainAxisSize.min,
  spacing: 6,
  children: [
    SizedBox(
      width: 16,
      height: height,
      child: dashed
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(width: 6, height: height, color: color),
                Container(width: 6, height: height, color: color),
              ],
            )
          : DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(height),
              ),
            ),
    ),
    Flexible(
      child: Text(label, style: context.type.labelSmall),
    ),
  ],
);

/// Within-cycle cumulative spend chart against the budget limit and linear
/// pace-to-limit reference line, with a vertical marker at today.
class BudgetPaceChart extends StatelessWidget {
  const BudgetPaceChart({
    super.key,
    required this.session,
    required this.projection,
    required this.title,
    this.onTapDay,
  });

  final Session session;
  final BudgetPaceProjection projection;
  final String title;

  /// Optional override used by tests; defaults to navigating to `/history`.
  final ValueChanged<Filter>? onTapDay;

  void _openFilter(BuildContext context, Filter filter) {
    final handler = onTapDay;
    if (handler != null) {
      handler(filter);
      return;
    }
    context.go('/history', extra: filter);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final calendar = CalendarFormatPreferences.fromPrefs(
      session.book?.prefs ?? const {},
    );
    final hidden = session.hidden;
    final overLimit = projection.hasLimit && projection.spent >= projection.limit;

    final (statusColor, statusIcon, statusText) = switch (
      projection.pacePositionLabel
    ) {
      'ahead of pace' => (
        overLimit ? c.error : c.secondary,
        overLimit ? Icons.warning_amber_rounded : Icons.trending_up_rounded,
        overLimit ? 'Over budget' : 'Ahead of pace',
      ),
      'behind pace' => (
        c.primary,
        Icons.trending_down_rounded,
        'Behind pace',
      ),
      'on pace' => (
        c.primary,
        Icons.check_circle_outline,
        'On pace',
      ),
      'cycle has not started' => (
        c.onSurfaceVariant,
        Icons.schedule_outlined,
        'Upcoming cycle',
      ),
      _ => (
        c.onSurfaceVariant,
        Icons.remove_circle_outline,
        'No limit set',
      ),
    };

    final semanticsLabel = hidden
        ? 'Budget pace graph for $title. Status: ${projection.pacePositionLabel}. Amounts are hidden.'
        : 'Budget pace graph for $title. Status: ${projection.pacePositionLabel}. '
              'Spent ${session.showMoney(projection.spent)}'
              '${projection.hasLimit ? ' of ${session.showMoney(projection.limit)}' : ''}. '
              'Tap a day to view transactions in History.';

    final lastDayIndex = projection.cycleDayCount > 1
        ? projection.cycleDayCount - 1
        : 1;
    final spendSpots = <FlSpot>[
      for (final d in projection.days)
        FlSpot(d.dayIndex.toDouble(), d.cumulativeSpent / 100),
    ];
    final endpoints = projection.paceLineEndpoints;
    final maxY = projection.maxAmount / 100;

    return Panel([
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          Text('Cycle pace · $title', style: context.type.titleMedium),
          _statusPill(
            context,
            label: statusText,
            color: statusColor,
            icon: statusIcon,
          ),
        ],
      ),
      if (hidden)
        Semantics(
          label: semanticsLabel,
          child: Text(
            'Show amounts to see your pace chart.',
            style: context.type.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
        )
      else if (projection.days.isEmpty)
        Semantics(
          label: semanticsLabel,
          child: Text(
            'This cycle has not started yet.',
            style: context.type.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
        )
      else ...[
        Semantics(
          label: semanticsLabel,
          child: RepaintBoundary(
            child: SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: lastDayIndex.toDouble(),
                  minY: 0,
                  maxY: maxY,
                  clipData: const FlClipData.all(),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: c.outlineVariant.withValues(alpha: 0.35),
                      strokeWidth: 1,
                    ),
                  ),
                  extraLinesData: ExtraLinesData(
                    verticalLines: [
                      if (projection.todayIndex != null)
                        VerticalLine(
                          x: projection.todayIndex!.toDouble(),
                          color: c.primary.withValues(alpha: 0.55),
                          strokeWidth: 1.5,
                          dashArray: const [4, 4],
                        ),
                    ],
                    horizontalLines: [
                      if (projection.hasLimit)
                        HorizontalLine(
                          y: projection.limit / 100,
                          color: c.error.withValues(alpha: 0.8),
                          strokeWidth: 1.5,
                          dashArray: const [6, 4],
                        ),
                    ],
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItems: (items) => [
                        for (final item in items)
                          if (item.barIndex == 0 &&
                              item.spotIndex < projection.days.length)
                            LineTooltipItem(
                              '${calendar.dateLabel(projection.days[item.spotIndex].date)}\n'
                              '${session.showMoney(projection.days[item.spotIndex].cumulativeSpent)}',
                              TextStyle(color: c.onPrimary),
                            )
                          else
                            null,
                      ],
                    ),
                    touchCallback: (event, response) {
                      if (event is! FlTapUpEvent) return;
                      final spots = response?.lineBarSpots;
                      if (spots == null || spots.isEmpty) return;
                      final spendSpot = spots
                          .where((s) => s.barIndex == 0)
                          .firstOrNull;
                      if (spendSpot == null) return;
                      final idx = spendSpot.spotIndex;
                      if (idx < 0 || idx >= projection.days.length) return;
                      final day = projection.days[idx];
                      _openFilter(
                        context,
                        Filter(
                          period: (start: day.date, end: tomorrow(day.date)),
                          account: projection.accountId,
                          kind: 'purchase',
                          ids: _categoryIds(projection.categoryId),
                        ),
                      );
                    },
                  ),
                  lineBarsData: [
                    // Bar 0: cumulative spend curve (always drawn)
                    LineChartBarData(
                      spots: spendSpots,
                      color: c.primary,
                      barWidth: 3,
                      isCurved: false,
                      dotData: FlDotData(
                        show: true,
                        checkToShowDot: (spot, _) {
                          final todayIdx = projection.todayIndex;
                          if (todayIdx != null) {
                            return spot.x == todayIdx.toDouble();
                          }
                          return spot == spendSpots.last;
                        },
                        getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                          radius: 5,
                          color: amber,
                          strokeColor: c.primary,
                          strokeWidth: 2,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: c.primary.withValues(alpha: 0.09),
                      ),
                    ),
                    // Bar 1: linear pace-to-limit line (only when limit > 0)
                    if (endpoints != null)
                      LineChartBarData(
                        spots: [
                          FlSpot(
                            endpoints.startDayIndex.toDouble(),
                            endpoints.startAmount / 100,
                          ),
                          FlSpot(
                            endpoints.endDayIndex.toDouble(),
                            endpoints.endAmount / 100,
                          ),
                        ],
                        color: c.secondary,
                        barWidth: 2,
                        isCurved: false,
                        dashArray: const [6, 4],
                        dotData: const FlDotData(show: false),
                      ),
                  ],
                ),
                duration: context.motion,
              ),
            ),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(calendar.dateLabel(projection.period.start), style: context.type.labelSmall),
            Text(
              calendar.dateLabel(
                projection.period.end.subtract(const Duration(microseconds: 1)),
              ),
              style: context.type.labelSmall,
            ),
          ],
        ),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            _legendItem(context, color: c.primary, label: 'Spend'),
            if (projection.hasLimit) ...[
              _legendItem(
                context,
                color: c.secondary,
                label: 'Pace',
                dashed: true,
                height: 2,
              ),
              _legendItem(
                context,
                color: c.error.withValues(alpha: 0.8),
                label: 'Limit',
                dashed: true,
                height: 2,
              ),
            ],
            if (projection.todayIndex != null)
              _legendItem(
                context,
                color: c.primary.withValues(alpha: 0.55),
                label: 'Today',
                dashed: true,
                height: 2,
              ),
          ],
        ),
        if (projection.paceDelta != null)
          Text(
            projection.paceDelta == 0
                ? 'Right on pace at ${session.showMoney(projection.spent)}.'
                : projection.paceDelta! > 0
                ? '${session.showMoney(projection.paceDelta!)} ahead of linear pace.'
                : '${session.showMoney(projection.paceDelta!.abs())} behind linear pace.',
            style: context.type.labelSmall?.copyWith(color: c.onSurfaceVariant),
          ),
      ],
    ]);
  }
}

/// Overlays the current cycle's cumulative spend curve on top of faded past
/// cycles for pace comparison (total budget or selected category).
class BudgetOverlayChart extends StatelessWidget {
  const BudgetOverlayChart({
    super.key,
    required this.session,
    required this.projection,
    required this.title,
    this.onTapFilter,
  });

  final Session session;
  final BudgetOverlayProjection projection;
  final String title;

  /// Optional override used by tests; defaults to navigating to `/history`.
  final ValueChanged<Filter>? onTapFilter;

  void _openFilter(BuildContext context, Filter filter) {
    final handler = onTapFilter;
    if (handler != null) {
      handler(filter);
      return;
    }
    context.go('/history', extra: filter);
  }

  String _curveLabel(CycleCurve curve) {
    if (curve.isCurrent) return 'Current cycle';
    final calendar = CalendarFormatPreferences.fromPrefs(
      session.book?.prefs ?? const {},
    );
    return calendar.dateLabel(curve.period.start);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hidden = session.hidden;
    final maxX = projection.maxDayCount > 1
        ? (projection.maxDayCount - 1).toDouble()
        : 1.0;
    final maxY = projection.maxAmount / 100;

    final semanticsLabel = hidden
        ? 'Cycle overlay graph for $title. ${projection.comparisonSummaryLabel}. Amounts are hidden.'
        : 'Cycle overlay graph for $title comparing ${projection.curves.length} cycles. '
              '${projection.comparisonSummaryLabel}. '
              'Tap the current cycle to open that day, or a past cycle to open that cycle range in History.';

    final bars = <LineChartBarData>[
      for (final curve in projection.curves)
        LineChartBarData(
          spots: [
            for (final d in curve.days)
              FlSpot(d.dayIndex.toDouble(), d.cumulativeSpent / 100),
          ],
          color: c.primary.withValues(alpha: curve.opacity),
          barWidth: curve.isCurrent ? 3 : 2,
          isCurved: false,
          dotData: curve.isCurrent && curve.days.isNotEmpty
              ? FlDotData(
                  show: true,
                  checkToShowDot: (spot, _) =>
                      spot.x == curve.days.last.dayIndex.toDouble(),
                  getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                    radius: 5,
                    color: amber,
                    strokeColor: c.primary,
                    strokeWidth: 2,
                  ),
                )
              : const FlDotData(show: false),
          belowBarData: curve.isCurrent
              ? BarAreaData(
                  show: true,
                  color: c.primary.withValues(alpha: 0.08),
                )
              : BarAreaData(show: false),
        ),
    ];

    final hasPoints = projection.curves.any((curve) => curve.days.isNotEmpty);

    return Panel([
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          Text('Cycle overlay · $title', style: context.type.titleMedium),
          Text(
            _capitalize(projection.comparisonSummaryLabel),
            style: context.type.labelSmall?.copyWith(color: c.onSurfaceVariant),
          ),
        ],
      ),
      if (hidden)
        Semantics(
          label: semanticsLabel,
          child: Text(
            'Show amounts to see your cycle overlay.',
            style: context.type.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
        )
      else if (!hasPoints)
        Semantics(
          label: semanticsLabel,
          child: Text(
            'No cycle activity yet.',
            style: context.type.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
        )
      else ...[
        Semantics(
          label: semanticsLabel,
          child: RepaintBoundary(
            child: SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: maxX,
                  minY: 0,
                  maxY: maxY,
                  clipData: const FlClipData.all(),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: c.outlineVariant.withValues(alpha: 0.35),
                      strokeWidth: 1,
                    ),
                  ),
                  extraLinesData: ExtraLinesData(
                    horizontalLines: [
                      if (projection.hasLimit)
                        HorizontalLine(
                          y: projection.limit / 100,
                          color: c.error.withValues(alpha: 0.65),
                          strokeWidth: 1.5,
                          dashArray: const [6, 4],
                        ),
                    ],
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItems: (items) => [
                        for (final item in items)
                          if (item.barIndex >= 0 &&
                              item.barIndex < projection.curves.length &&
                              item.spotIndex >= 0 &&
                              item.spotIndex <
                                  projection.curves[item.barIndex].days.length)
                            LineTooltipItem(
                              '${_curveLabel(projection.curves[item.barIndex])}\n'
                              '${session.showMoney(projection.curves[item.barIndex].days[item.spotIndex].cumulativeSpent)}',
                              TextStyle(color: c.onPrimary),
                            )
                          else
                            null,
                      ],
                    ),
                    touchCallback: (event, response) {
                      if (event is! FlTapUpEvent) return;
                      final spots = response?.lineBarSpots;
                      if (spots == null || spots.isEmpty) return;
                      // Prefer the emphasized current cycle when overlapping.
                      final chosen =
                          spots
                              .where(
                                (s) =>
                                    s.barIndex >= 0 &&
                                    s.barIndex < projection.curves.length &&
                                    projection.curves[s.barIndex].isCurrent,
                              )
                              .firstOrNull ??
                          spots.first;
                      if (chosen.barIndex < 0 ||
                          chosen.barIndex >= projection.curves.length) {
                        return;
                      }
                      final curve = projection.curves[chosen.barIndex];
                      final ids = _categoryIds(projection.categoryId);
                      if (curve.isCurrent &&
                          chosen.spotIndex >= 0 &&
                          chosen.spotIndex < curve.days.length) {
                        final day = curve.days[chosen.spotIndex];
                        _openFilter(
                          context,
                          Filter(
                            period: (start: day.date, end: tomorrow(day.date)),
                            account: projection.accountId,
                            kind: 'purchase',
                            ids: ids,
                          ),
                        );
                      } else {
                        _openFilter(
                          context,
                          Filter(
                            period: curve.period,
                            account: projection.accountId,
                            kind: 'purchase',
                            ids: ids,
                          ),
                        );
                      }
                    },
                  ),
                  lineBarsData: bars,
                ),
                duration: context.motion,
              ),
            ),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text('Day 1', style: context.type.labelSmall),
            Text('Day ${projection.maxDayCount}', style: context.type.labelSmall),
          ],
        ),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            for (final curve in projection.curves.reversed)
              _legendItem(
                context,
                color: c.primary.withValues(alpha: curve.opacity),
                label: _curveLabel(curve),
                height: curve.isCurrent ? 3 : 2,
              ),
            if (projection.hasLimit)
              _legendItem(
                context,
                color: c.error.withValues(alpha: 0.65),
                label: 'Limit',
                dashed: true,
                height: 2,
              ),
          ],
        ),
      ],
    ]);
  }
}

String _capitalize(String value) {
  if (value.isEmpty) return value;
  return '${value[0].toUpperCase()}${value.substring(1)}';
}
