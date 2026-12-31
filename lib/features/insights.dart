import 'package:fl_chart/fl_chart.dart';
import 'common.dart';
import 'activity.dart';

class Insights extends StatefulWidget {
  const Insights(this.s, {super.key});
  final Session s;
  @override
  State<Insights> createState() => _InsightsState();
}

class _InsightsState extends State<Insights> {
  int mode = 0;
  String? account;
  Ledger? _lastBook;
  DateTime? _lastNow;
  int? _lastMode;
  String? _lastAccount;
  Period? _cachedPeriod;
  Report? _cachedReport;
  List<DateTime>? _cachedDays;
  List<FlSpot>? _cachedSpots;

  @override
  Widget build(BuildContext context) {
    final s = widget.s,
        b = s.book!,
        now = dateOnly(DateTime.now()),
        c = context.colors;
    if (_cachedReport == null ||
        !identical(_lastBook, b) ||
        _lastNow != now ||
        _lastMode != mode ||
        _lastAccount != account) {
      _lastBook = b;
      _lastNow = now;
      _lastMode = mode;
      _lastAccount = account;
      final period = mode == 2
          ? (
              start: DateTime(now.year, now.month, now.day - 6),
              end: tomorrow(now),
            )
          : b.cycle(now, -mode);
      final p = (
        start: period.start,
        end: period.end.isAfter(now) ? tomorrow(now) : period.end,
      );
      final r = Report(b, p, now, account: account);
      _cachedPeriod = p;
      _cachedReport = r;
      _cachedDays = r.daily.keys.toList();
      _cachedSpots = [
        for (final (i, n) in r.daily.values.indexed)
          FlSpot(i.toDouble(), n / 100),
      ];
    }
    final p = _cachedPeriod!,
        r = _cachedReport!,
        days = _cachedDays!,
        spots = _cachedSpots!;
    void day(int i) {
      if (i >= 0 && i < days.length) {
        context.go(
          '/history',
          extra: Filter(
            period: (start: days[i], end: tomorrow(days[i])),
            account: account,
            kind: 'purchase',
          ),
        );
      }
    }

    void category(int i) {
      if (i >= 0 && i < r.slices.length) {
        context.go(
          '/history',
          extra: Filter(
            period: p,
            account: account,
            kind: 'purchase',
            ids: r.slices[i].ids,
          ),
        );
      }
    }

    final palette = [
      c.primary,
      c.secondary,
      const Color(0xff72949b),
      const Color(0xffba7658),
      const Color(0xff9684b0),
      softSage,
    ];
    return ListView(
      padding: EdgeInsets.all(context.gutter),
      children: [
        Text('Insights', style: context.type.headlineSmall),
        const SizedBox(height: 10),
        choices(
          {0: 'This cycle', 1: 'Last cycle', 2: 'Last 7d'},
          mode,
          (i) => setState(() => mode = i),
        ),
        const SizedBox(height: 10),
        pick('Account', account ?? '', {
          '': 'All accounts',
          for (final a in b.accounts) a.id: a.name,
        }, (v) => setState(() => account = v.isEmpty ? null : v)),
        Panel([
          const Text('Total spent'),
          Figure(s.show(r.total)),
          if (s.hidden)
            const Text('Show amounts to see your charts.')
          else if (r.slices.isEmpty)
            const Text('No spending in this period.')
          else ...[
            Semantics(
              label:
                  'Daily spending, ${money(r.total)}. See daily details below.',
              child: SizedBox(
                height: 190,
                child: LineChart(
                  LineChartData(
                    minX: 0,
                    maxX: spots.length > 1 ? spots.last.x : 1,
                    minY: 0,
                    maxY: r.chartMax,
                    titlesData: const FlTitlesData(show: false),
                    borderData: FlBorderData(show: false),
                    gridData: const FlGridData(drawVerticalLine: false),
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipItems: (items) => [
                          for (final item in items)
                            LineTooltipItem(
                              money(r.daily[days[item.spotIndex]]!),
                              const TextStyle(color: Colors.white),
                            ),
                        ],
                      ),
                      touchCallback: (event, response) {
                        final points = response?.lineBarSpots;
                        if (event is FlTapUpEvent &&
                            points != null &&
                            points.isNotEmpty) {
                          day(points.first.spotIndex);
                        }
                      },
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        color: c.primary,
                        barWidth: 3,
                        isCurved: false,
                        dotData: FlDotData(
                          show: true,
                          checkToShowDot: (spot, _) => spot.y == r.peak / 100,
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
                    ],
                  ),
                  duration: context.motion,
                ),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(dayLabel(days.first), style: context.type.labelSmall),
                Text(dayLabel(days.last), style: context.type.labelSmall),
              ],
            ),
            ExpansionTile(
              title: const Text('Daily details'),
              children: [
                for (final (i, d) in days.indexed)
                  ListTile(
                    title: Text(dayLabel(d)),
                    subtitle: Text(money(r.daily[d]!)),
                    onTap: () => day(i),
                  ),
              ],
            ),
          ],
        ]),
        if (!s.hidden && r.slices.isNotEmpty)
          Panel([
            Text('Top categories', style: context.type.titleLarge),
            Semantics(
              label: 'Category spending by share. Select a category below.',
              child: LayoutBuilder(
                builder: (context, box) {
                  final size = box.maxWidth.clamp(0.0, 240.0);
                  return Center(
                    child: SizedBox.square(
                      dimension: size,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          PieChart(
                            PieChartData(
                              centerSpaceRadius: size * .35,
                              sectionsSpace: 2,
                              pieTouchData: PieTouchData(
                                touchCallback: (event, response) {
                                  if (event is FlTapUpEvent) {
                                    category(
                                      response
                                              ?.touchedSection
                                              ?.touchedSectionIndex ??
                                          -1,
                                    );
                                  }
                                },
                              ),
                              sections: [
                                for (final (i, slice) in r.slices.indexed)
                                  PieChartSectionData(
                                    value: slice.value.toDouble(),
                                    showTitle: false,
                                    radius: size * .085,
                                    color: palette[i],
                                  ),
                              ],
                            ),
                            duration: context.motion,
                          ),
                          IgnorePointer(
                            child: SizedBox(
                              width: size * .58,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  children: [
                                    const Text('Total spend'),
                                    Text(
                                      money(r.total),
                                      style: context.type.titleLarge,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            for (final (i, slice) in r.slices.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(radius: 7, backgroundColor: palette[i]),
                title: Text(
                  slice.ids.length == 1
                      ? b.categoryName(slice.ids.single)
                      : 'Other',
                ),
                subtitle: Text(money(slice.value)),
                onTap: () => category(i),
              ),
          ]),
      ],
    );
  }
}
