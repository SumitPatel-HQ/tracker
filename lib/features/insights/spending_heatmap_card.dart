import '../../domain/insights_report.dart';
import '../calendar_format_settings.dart';
import '../common.dart';

/// Calendar heatmap showing daily spending intensity grouped by month.
///
/// Zero-spend days are calm empty cells, future days never appear as spending,
/// and tapping any non-future day drills down to History (while also providing
/// accessible text summaries so day totals never rely on color alone).
class SpendingHeatmapCard extends StatelessWidget {
  const SpendingHeatmapCard({
    super.key,
    required this.session,
    required this.series,
    required this.onLoadOlder,
    required this.onTapDay,
  });

  final Session session;
  final HeatmapSeries series;
  final VoidCallback onLoadOlder;
  final ValueChanged<DateTime> onTapDay;

  CalendarFormatPreferences get _calendar =>
      CalendarFormatPreferences.fromPrefs(session.book?.prefs ?? const {});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hidden = session.hidden;

    return Panel([
      Text('Spending calendar', style: context.type.titleLarge),
      Text(
        'Daily spending intensity by month. Tap a day to view transactions.',
        style: context.type.labelSmall?.copyWith(color: c.onSurfaceVariant),
      ),
      if (hidden)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Show amounts to see your spending calendar.',
            style: context.type.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
        )
      else ...[
        _IntensityLegend(),
        for (final month in series.months) ...[
          const SizedBox(height: 8),
          _MonthGrid(
            month: month,
            formatMoney: session.showMoney,
            calendar: _calendar,
            onTapDay: onTapDay,
          ),
        ],
        if (!series.hasData)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'No spending recorded in these months.',
              style: context.type.labelSmall?.copyWith(
                color: c.onSurfaceVariant,
              ),
            ),
          ),
      ],
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onLoadOlder,
          icon: const Icon(Icons.calendar_month_outlined),
          label: const Text('Load older months'),
        ),
      ),
    ]);
  }
}

class _IntensityLegend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 4,
      children: [
        Text('Less', style: context.type.labelSmall),
        const SizedBox(width: 4),
        for (var level = 0; level <= 4; level++)
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: _cellColor(c, level, false),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: level == 0
                    ? c.outlineVariant.withValues(alpha: 0.4)
                    : Colors.transparent,
              ),
            ),
          ),
        const SizedBox(width: 4),
        Text('More', style: context.type.labelSmall),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.formatMoney,
    required this.calendar,
    required this.onTapDay,
  });

  final HeatmapMonth month;
  final String Function(int) formatMoney;
  final CalendarFormatPreferences calendar;
  final ValueChanged<DateTime> onTapDay;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Domain offset is Monday-based; recompute for the chosen first weekday.
    final firstWeekdayOffset =
        (month.days.first.date.weekday - calendar.gridFirstWeekday) % 7;
    final totalCells = firstWeekdayOffset + month.days.length;
    final rowCount = (totalCells / 7).ceil();
    final monthLabel = calendar.monthLabel(month.year, month.month);

    return Semantics(
      label: '$monthLabel, total spent ${formatMoney(month.totalSpent)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(monthLabel, style: context.type.titleMedium),
              Text(
                formatMoney(month.totalSpent),
                style: context.type.labelMedium?.copyWith(
                  color: c.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          WeekdayHeaderRow(
            calendar,
            style: context.type.labelSmall?.copyWith(
              color: c.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          for (var r = 0; r < rowCount; r++) ...[
            if (r > 0) const SizedBox(height: 4),
            Row(
              children: [
                for (var col = 0; col < 7; col++) ...[
                  if (col > 0) const SizedBox(width: 4),
                  Expanded(
                    child: _DayCell(
                      day: _dayAt(month, r * 7 + col, firstWeekdayOffset),
                      formatMoney: formatMoney,
                      calendar: calendar,
                      onTapDay: onTapDay,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  HeatmapDay? _dayAt(HeatmapMonth m, int gridIndex, int firstWeekdayOffset) {
    final dayIdx = gridIndex - firstWeekdayOffset;
    if (dayIdx < 0 || dayIdx >= m.days.length) return null;
    return m.days[dayIdx];
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.formatMoney,
    required this.calendar,
    required this.onTapDay,
  });

  final HeatmapDay? day;
  final String Function(int) formatMoney;
  final CalendarFormatPreferences calendar;
  final ValueChanged<DateTime> onTapDay;

  @override
  Widget build(BuildContext context) {
    final d = day;
    if (d == null) return const SizedBox(height: 32);

    final c = context.colors;
    final fill = _cellColor(c, d.intensity, d.isFuture);
    final label = d.isFuture
        ? '${calendar.dateLabel(d.date)}, future day'
        : d.spent > 0
        ? '${calendar.dateLabel(d.date)}, spent ${formatMoney(d.spent)}'
        : '${calendar.dateLabel(d.date)}, no spending';

    final textColor = d.isFuture
        ? c.onSurfaceVariant.withValues(alpha: 0.45)
        : d.intensity >= 4
        ? c.onPrimary
        : c.onSurface;

    return Semantics(
      button: !d.isFuture,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: d.isFuture
            ? '${calendar.dateLabel(d.date)} · Future'
            : '${calendar.dateLabel(d.date)} · ${formatMoney(d.spent)}',
        child: Material(
          color: fill,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: d.isFuture ? null : () => onTapDay(d.date),
            child: Container(
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: d.isFuture
                      ? c.outlineVariant.withValues(alpha: 0.25)
                      : d.intensity == 0
                      ? c.outlineVariant.withValues(alpha: 0.35)
                      : Colors.transparent,
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${d.date.day}',
                  style: context.type.labelSmall?.copyWith(color: textColor),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Color _cellColor(ColorScheme c, int intensity, bool isFuture) {
  if (isFuture) return Colors.transparent;
  return switch (intensity) {
    0 => c.surfaceContainerLow,
    1 => c.primary.withValues(alpha: 0.16),
    2 => c.primary.withValues(alpha: 0.30),
    3 => c.primary.withValues(alpha: 0.48),
    _ => c.primary,
  };
}
