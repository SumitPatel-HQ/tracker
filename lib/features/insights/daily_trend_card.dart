import 'package:fl_chart/fl_chart.dart';
import '../../domain/insights_report.dart';
import '../calendar_format_settings.dart';
import '../common.dart';

/// Daily trend card supporting Per-period (expense + income) and Cumulative
/// (running net total) modes. Straight segments only per `spec.md`.
class DailyTrendCard extends StatelessWidget {
  const DailyTrendCard({
    super.key,
    required this.session,
    required this.trend,
    required this.trendMode,
    required this.onTrendModeChanged,
    required this.onTapDay,
  });

  final Session session;
  final DailyTrendProjection trend;
  final TrendMode trendMode;
  final ValueChanged<TrendMode> onTrendModeChanged;
  final ValueChanged<DateTime> onTapDay;

  CalendarFormatPreferences get _calendar => CalendarFormatPreferences.fromPrefs(
    session.book?.prefs ?? const {},
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hidden = session.hidden;
    final isCumulative = trendMode == TrendMode.cumulative;

    final maxY = isCumulative
        ? _axisBound(trend.maxCumulative, positive: true)
        : _perPeriodMaxY(trend.maxPerPeriod);
    final minY = isCumulative
        ? _axisBound(trend.minCumulative, positive: false)
        : 0.0;

    final spentSpots = [
      for (final (i, v) in trend.spent.indexed) FlSpot(i.toDouble(), v / 100),
    ];
    final incomeSpots = [
      for (final (i, v) in trend.income.indexed) FlSpot(i.toDouble(), v / 100),
    ];
    final cumulativeSpots = [
      for (final (i, v) in trend.cumulativeNet.indexed)
        FlSpot(i.toDouble(), v / 100),
    ];

    final summaryText = hidden
        ? 'Daily trend hidden while amounts are hidden.'
        : isCumulative
        ? 'Cumulative daily net total, ${session.showMoney(trend.totalNet)}. Spent ${session.showMoney(trend.totalSpent)}, income ${session.showMoney(trend.totalIncome)}. See daily details below.'
        : 'Daily spending ${session.showMoney(trend.totalSpent)} and income ${session.showMoney(trend.totalIncome)}. See daily details below.';

    return Panel([
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCumulative ? 'Net total' : 'Total spent',
                  style: context.type.labelMedium?.copyWith(
                    color: c.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Figure(
                  session.show(isCumulative ? trend.totalNet : trend.totalSpent),
                ),
              ],
            ),
          ),
          if (!hidden && !isCumulative && trend.totalIncome > 0) ...[
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Income',
                  style: context.type.labelMedium?.copyWith(color: c.secondary),
                ),
                const SizedBox(height: 4),
                Text(
                  session.showMoney(trend.totalIncome),
                  style: context.type.titleLarge?.copyWith(
                    color: c.secondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      choices<TrendMode>(
        const {
          TrendMode.perPeriod: 'Per period',
          TrendMode.cumulative: 'Cumulative',
        },
        trendMode,
        onTrendModeChanged,
      ),
      if (hidden)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Show amounts to see your charts.',
            style: context.type.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
        )
      else if (!trend.hasData)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'No activity in this period.',
            style: context.type.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
        )
      else ...[
        if (!isCumulative)
          _LegendRow(
            items: [
              (color: c.primary, label: 'Expense'),
              if (trend.totalIncome > 0) (color: c.secondary, label: 'Income'),
            ],
          ),
        Semantics(
          label: summaryText,
          child: SizedBox(
            height: 192,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: trend.days.length > 1
                    ? (trend.days.length - 1).toDouble()
                    : 1,
                minY: minY,
                maxY: maxY,
                titlesData: const FlTitlesData(show: false),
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
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipItems: (items) => [
                      for (final item in items)
                        LineTooltipItem(
                          _tooltipLabel(
                            trend,
                            item.spotIndex,
                            item.barIndex,
                            isCumulative,
                          ),
                          const TextStyle(color: Colors.white),
                        ),
                    ],
                  ),
                  touchCallback: (event, response) {
                    final points = response?.lineBarSpots;
                    if (event is FlTapUpEvent &&
                        points != null &&
                        points.isNotEmpty) {
                      final idx = points.first.spotIndex;
                      if (idx >= 0 && idx < trend.days.length) {
                        onTapDay(trend.days[idx]);
                      }
                    }
                  },
                ),
                lineBarsData: isCumulative
                    ? [
                        LineChartBarData(
                          spots: cumulativeSpots,
                          color: c.primary,
                          barWidth: 3,
                          isCurved: false,
                          dotData: FlDotData(
                            show: true,
                            checkToShowDot: (spot, _) =>
                                spot.x ==
                                (cumulativeSpots.length - 1).toDouble(),
                            getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                              radius: 4.5,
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
                          spots: spentSpots,
                          color: c.primary,
                          barWidth: 3,
                          isCurved: false,
                          dotData: FlDotData(
                            show: trend.peakSpent > 0,
                            checkToShowDot: (spot, _) =>
                                spot.y == trend.peakSpent / 100,
                            getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                              radius: 5,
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
                        if (trend.totalIncome > 0)
                          LineChartBarData(
                            spots: incomeSpots,
                            color: c.secondary,
                            barWidth: 2.5,
                            isCurved: false,
                            dotData: FlDotData(
                              show: true,
                              checkToShowDot: (spot, _) => spot.y > 0,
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
            ),
          ),
        ),
        if (trend.days.isNotEmpty)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_calendar.dateLabel(trend.days.first), style: context.type.labelSmall),
              Text(_calendar.dateLabel(trend.days.last), style: context.type.labelSmall),
            ],
          ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Daily details'),
          children: [
            for (final (i, d) in trend.days.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_calendar.dateLabel(d)),
                subtitle: Text(
                  isCumulative
                      ? 'Net ${session.showMoney(trend.cumulativeNet[i])}'
                      : trend.income[i] > 0
                      ? 'Spent ${session.showMoney(trend.spent[i])} · Income ${session.showMoney(trend.income[i])}'
                      : 'Spent ${session.showMoney(trend.spent[i])}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onTapDay(d),
              ),
          ],
        ),
      ],
    ]);
  }

  String _tooltipLabel(
    DailyTrendProjection t,
    int spotIndex,
    int barIndex,
    bool isCumulative,
  ) {
    if (spotIndex < 0 || spotIndex >= t.days.length) return '';
    final label = _calendar.dateLabel(t.days[spotIndex]);
    if (isCumulative) {
      return '$label\nNet ${session.showMoney(t.cumulativeNet[spotIndex])}';
    }
    if (barIndex == 1) {
      return '$label\nIncome ${session.showMoney(t.income[spotIndex])}';
    }
    return '$label\nSpent ${session.showMoney(t.spent[spotIndex])}';
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.items});
  final List<({Color color, String label})> items;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 16,
    runSpacing: 8,
    children: [
      for (final item in items)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: item.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(item.label, style: context.type.labelSmall),
          ],
        ),
    ],
  );
}

double _perPeriodMaxY(int maxPaise) => maxPaise < 8000 ? 100 : maxPaise / 80;

double _axisBound(int paise, {required bool positive}) {
  if (positive) {
    return paise <= 0 ? 100 : paise / 80;
  }
  return paise >= 0 ? 0 : paise / 80;
}
