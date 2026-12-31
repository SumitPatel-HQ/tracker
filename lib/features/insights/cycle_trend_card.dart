import 'package:fl_chart/fl_chart.dart';
import '../../domain/insights_report.dart';
import '../calendar_format_settings.dart';
import '../common.dart';

/// Multi-cycle trend card with Line / Bars toggle, Per-period / Cumulative
/// modes, load-older-cycles action, and drill-down to History per cycle.
class CycleTrendCard extends StatelessWidget {
  const CycleTrendCard({
    super.key,
    required this.session,
    required this.series,
    required this.chartStyle,
    required this.trendMode,
    required this.onChartStyleChanged,
    required this.onTrendModeChanged,
    required this.onLoadOlder,
    required this.onTapCycle,
  });

  final Session session;
  final CycleSeries series;
  final CycleChartStyle chartStyle;
  final TrendMode trendMode;
  final ValueChanged<CycleChartStyle> onChartStyleChanged;
  final ValueChanged<TrendMode> onTrendModeChanged;
  final VoidCallback onLoadOlder;
  final ValueChanged<Period> onTapCycle;

  CalendarFormatPreferences get _calendar =>
      CalendarFormatPreferences.fromPrefs(session.book?.prefs ?? const {});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hidden = session.hidden;
    final isCumulative = trendMode == TrendMode.cumulative;
    final isBars = chartStyle == CycleChartStyle.bars;

    final maxY = isCumulative
        ? (series.maxCumulative <= 0 ? 100.0 : series.maxCumulative / 80)
        : (series.maxPerPeriod < 8000 ? 100.0 : series.maxPerPeriod / 80);
    final minY = isCumulative
        ? (series.minCumulative >= 0 ? 0.0 : series.minCumulative / 80)
        : 0.0;

    final summaryText = hidden
        ? 'Multi-cycle trend hidden while amounts are hidden.'
        : isCumulative
        ? 'Multi-cycle cumulative net trend over ${series.points.length} cycles, net ${session.showMoney(series.totalNet)}.'
        : 'Multi-cycle trend over ${series.points.length} cycles, spent ${session.showMoney(series.totalSpent)}, income ${session.showMoney(series.totalIncome)}.';

    return Panel([
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cycle trend', style: context.type.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Last ${series.points.length} budget cycles',
                  style: context.type.labelSmall?.copyWith(
                    color: c.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (!hidden)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  isCumulative ? 'Running net' : 'Net',
                  style: context.type.labelSmall?.copyWith(
                    color: c.onSurfaceVariant,
                  ),
                ),
                Text(
                  session.showMoney(series.totalNet),
                  style: context.type.labelLarge?.copyWith(
                    color: series.totalNet < 0 ? c.error : c.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
        ],
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          choices<CycleChartStyle>(
            const {CycleChartStyle.line: 'Line', CycleChartStyle.bars: 'Bars'},
            chartStyle,
            onChartStyleChanged,
          ),
          choices<TrendMode>(
            const {
              TrendMode.perPeriod: 'Per period',
              TrendMode.cumulative: 'Cumulative',
            },
            trendMode,
            onTrendModeChanged,
          ),
        ],
      ),
      if (hidden)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Show amounts to see your cycle trend.',
            style: context.type.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
        )
      else if (!series.hasData)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'No activity across these cycles yet.',
            style: context.type.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
        )
      else ...[
        if (!isCumulative)
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _LegendDot(color: c.primary, label: 'Expense'),
              _LegendDot(color: c.secondary, label: 'Income'),
            ],
          ),
        Semantics(
          label: summaryText,
          child: SizedBox(
            height: 208,
            child: isBars
                ? _CycleBars(
                    series: series,
                    isCumulative: isCumulative,
                    minY: minY,
                    maxY: maxY,
                    formatMoney: session.showMoney,
                    calendar: _calendar,
                    onTapCycle: onTapCycle,
                  )
                : _CycleLine(
                    series: series,
                    isCumulative: isCumulative,
                    minY: minY,
                    maxY: maxY,
                    formatMoney: session.showMoney,
                    calendar: _calendar,
                    onTapCycle: onTapCycle,
                  ),
          ),
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Cycle details'),
          children: [
            for (final pt in series.points.reversed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${_calendar.dateLabel(pt.period.start)} – ${_calendar.dateLabel(pt.period.end.subtract(const Duration(days: 1)))}',
                ),
                subtitle: Text(
                  isCumulative
                      ? 'Net ${session.showMoney(pt.net)} · Running ${session.showMoney(pt.cumulativeNet)}'
                      : 'Spent ${session.showMoney(pt.spent)} · Income ${session.showMoney(pt.income)}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onTapCycle(pt.period),
              ),
          ],
        ),
      ],
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onLoadOlder,
          icon: const Icon(Icons.history),
          label: const Text('Load older cycles'),
        ),
      ),
    ]);
  }
}

class _CycleLine extends StatelessWidget {
  const _CycleLine({
    required this.series,
    required this.isCumulative,
    required this.minY,
    required this.maxY,
    required this.formatMoney,
    required this.calendar,
    required this.onTapCycle,
  });

  final CycleSeries series;
  final bool isCumulative;
  final double minY;
  final double maxY;
  final String Function(int) formatMoney;
  final CalendarFormatPreferences calendar;
  final ValueChanged<Period> onTapCycle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pts = series.points;
    final showEvery = pts.length <= 6 ? 1 : (pts.length / 4).ceil();

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: pts.length > 1 ? (pts.length - 1).toDouble() : 1,
        minY: minY,
        maxY: maxY,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(drawVerticalLine: false),
        extraLinesData: isCumulative && minY < 0
            ? ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: 0,
                    color: c.outlineVariant,
                    strokeWidth: 1,
                    dashArray: const [4, 4],
                  ),
                ],
              )
            : const ExtraLinesData(),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final idx = value.round();
                if (idx < 0 || idx >= pts.length) return const SizedBox();
                if (idx % showEvery != 0 && idx != pts.length - 1) {
                  return const SizedBox();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    calendar.cycleLabel(pts[idx].period),
                    style: context.type.labelSmall,
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (items) => [
              for (final item in items)
                LineTooltipItem(
                  _cycleLineTooltip(pts, item.spotIndex, item.barIndex),
                  const TextStyle(color: Colors.white),
                ),
            ],
          ),
          touchCallback: (event, response) {
            final spots = response?.lineBarSpots;
            if (event is FlTapUpEvent && spots != null && spots.isNotEmpty) {
              final idx = spots.first.spotIndex;
              if (idx >= 0 && idx < pts.length) onTapCycle(pts[idx].period);
            }
          },
        ),
        lineBarsData: isCumulative
            ? [
                LineChartBarData(
                  spots: [
                    for (final (i, p) in pts.indexed)
                      FlSpot(i.toDouble(), p.cumulativeNet / 100),
                  ],
                  color: c.primary,
                  barWidth: 3,
                  isCurved: false,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                      radius: 4,
                      color: amber,
                      strokeColor: c.primary,
                      strokeWidth: 2,
                    ),
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    color: c.primary.withValues(alpha: .09),
                  ),
                ),
              ]
            : [
                LineChartBarData(
                  spots: [
                    for (final (i, p) in pts.indexed)
                      FlSpot(i.toDouble(), p.spent / 100),
                  ],
                  color: c.primary,
                  barWidth: 3,
                  isCurved: false,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                      radius: 4,
                      color: amber,
                      strokeColor: c.primary,
                      strokeWidth: 2,
                    ),
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    color: c.primary.withValues(alpha: .08),
                  ),
                ),
                if (series.totalIncome > 0)
                  LineChartBarData(
                    spots: [
                      for (final (i, p) in pts.indexed)
                        FlSpot(i.toDouble(), p.income / 100),
                    ],
                    color: c.secondary,
                    barWidth: 2.5,
                    isCurved: false,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                        radius: 3.5,
                        color: c.secondary,
                        strokeColor: c.surface,
                        strokeWidth: 1.5,
                      ),
                    ),
                  ),
              ],
      ),
      duration: context.motion,
    );
  }

  String _cycleLineTooltip(List<CyclePoint> pts, int idx, int barIndex) {
    if (idx < 0 || idx >= pts.length) return '';
    final p = pts[idx];
    if (isCumulative) {
      return '${calendar.cycleLabel(p.period)}\nNet ${formatMoney(p.cumulativeNet)}';
    }
    if (barIndex == 1) {
      return '${calendar.cycleLabel(p.period)}\nIncome ${formatMoney(p.income)}';
    }
    return '${calendar.cycleLabel(p.period)}\nSpent ${formatMoney(p.spent)}';
  }
}

class _CycleBars extends StatelessWidget {
  const _CycleBars({
    required this.series,
    required this.isCumulative,
    required this.minY,
    required this.maxY,
    required this.formatMoney,
    required this.calendar,
    required this.onTapCycle,
  });

  final CycleSeries series;
  final bool isCumulative;
  final double minY;
  final double maxY;
  final String Function(int) formatMoney;
  final CalendarFormatPreferences calendar;
  final ValueChanged<Period> onTapCycle;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pts = series.points;
    final showEvery = pts.length <= 6 ? 1 : (pts.length / 4).ceil();
    final barWidth = pts.length <= 6 ? 12.0 : 6.0;

    return BarChart(
      BarChartData(
        minY: minY,
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(drawVerticalLine: false),
        extraLinesData: isCumulative && minY < 0
            ? ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: 0,
                    color: c.outlineVariant,
                    strokeWidth: 1,
                    dashArray: const [4, 4],
                  ),
                ],
              )
            : const ExtraLinesData(),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final idx = value.round();
                if (idx < 0 || idx >= pts.length) return const SizedBox();
                if (idx % showEvery != 0 && idx != pts.length - 1) {
                  return const SizedBox();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    calendar.cycleLabel(pts[idx].period),
                    style: context.type.labelSmall,
                  ),
                );
              },
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final p = pts[groupIndex];
              final label = isCumulative
                  ? '${calendar.cycleLabel(p.period)}\nNet ${formatMoney(p.cumulativeNet)}'
                  : rodIndex == 0
                  ? '${calendar.cycleLabel(p.period)}\nSpent ${formatMoney(p.spent)}'
                  : '${calendar.cycleLabel(p.period)}\nIncome ${formatMoney(p.income)}';
              return BarTooltipItem(
                label,
                const TextStyle(color: Colors.white),
              );
            },
          ),
          touchCallback: (event, response) {
            final spot = response?.spot;
            if (event is FlTapUpEvent && spot != null) {
              final idx = spot.touchedBarGroupIndex;
              if (idx >= 0 && idx < pts.length) onTapCycle(pts[idx].period);
            }
          },
        ),
        barGroups: [
          for (final (i, p) in pts.indexed)
            BarChartGroupData(
              x: i,
              barsSpace: 4,
              barRods: isCumulative
                  ? [
                      BarChartRodData(
                        toY: p.cumulativeNet / 100,
                        width: barWidth * 1.3,
                        color: p.cumulativeNet < 0 ? c.error : c.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ]
                  : [
                      BarChartRodData(
                        toY: p.spent / 100,
                        width: barWidth,
                        color: c.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      if (series.totalIncome > 0)
                        BarChartRodData(
                          toY: p.income / 100,
                          width: barWidth,
                          color: c.secondary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                    ],
            ),
        ],
      ),
      duration: context.motion,
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 8),
      Text(label, style: context.type.labelSmall),
    ],
  );
}
