import '../domain/insights_report.dart';
import 'activity.dart';
import 'common.dart';
import 'insights/category_ring_card.dart';
import 'insights/cycle_trend_card.dart';
import 'insights/daily_trend_card.dart';
import 'insights/spending_heatmap_card.dart';

class Insights extends StatefulWidget {
  const Insights(this.s, {super.key});
  final Session s;
  @override
  State<Insights> createState() => _InsightsState();
}

class _InsightsState extends State<Insights> {
  int _mode = 0;
  String? _account;
  TrendMode _dailyTrendMode = TrendMode.perPeriod;
  TrendMode _cycleTrendMode = TrendMode.perPeriod;
  CycleChartStyle _cycleChartStyle = CycleChartStyle.line;
  String _ringKind = 'purchase';
  int _cycleCount = 6;
  int _monthCount = 3;

  Ledger? _lastBook;
  DateTime? _lastNow;
  int? _lastMode;
  String? _lastAccount;
  int? _lastCycleCount;
  int? _lastMonthCount;

  Period? _cachedPeriod;
  DailyTrendProjection? _cachedDaily;
  CategoryRingData? _cachedExpenseRing;
  CategoryRingData? _cachedIncomeRing;
  CycleSeries? _cachedCycles;
  HeatmapSeries? _cachedHeatmap;

  void _ensureProjections(Ledger b, DateTime now) {
    final baseChanged =
        !identical(_lastBook, b) ||
        _lastNow != now ||
        _lastAccount != _account;
    final periodChanged = baseChanged || _lastMode != _mode;
    final cyclesChanged = baseChanged || _lastCycleCount != _cycleCount;
    final heatmapChanged = baseChanged || _lastMonthCount != _monthCount;

    if (periodChanged || _cachedDaily == null) {
      final raw = _mode == 2
          ? (
              start: DateTime(now.year, now.month, now.day - 6),
              end: tomorrow(now),
            )
          : b.cycle(now, -_mode);
      final p = (
        start: raw.start,
        end: raw.end.isAfter(now) ? tomorrow(now) : raw.end,
      );
      final daily = DailyTrendProjection.build(b, p, now, account: _account);
      _cachedPeriod = p;
      _cachedDaily = daily;
      _cachedExpenseRing = CategoryRingData.fromTotals(
        b,
        daily.expenseByCategory,
        kind: 'purchase',
      );
      _cachedIncomeRing = CategoryRingData.fromTotals(
        b,
        daily.incomeByCategory,
        kind: 'income',
      );
    }

    if (cyclesChanged || _cachedCycles == null) {
      _cachedCycles = CycleSeries.build(
        b,
        now,
        cycleCount: _cycleCount,
        account: _account,
      );
    }

    if (heatmapChanged || _cachedHeatmap == null) {
      _cachedHeatmap = HeatmapSeries.build(
        b,
        now,
        monthCount: _monthCount,
        account: _account,
      );
    }

    _lastBook = b;
    _lastNow = now;
    _lastMode = _mode;
    _lastAccount = _account;
    _lastCycleCount = _cycleCount;
    _lastMonthCount = _monthCount;
  }

  void _openDay(DateTime day) {
    context.go(
      '/history',
      extra: Filter(
        period: (start: day, end: tomorrow(day)),
        account: _account,
        kind: 'purchase',
      ),
    );
  }

  void _openCycle(Period period) {
    context.go(
      '/history',
      extra: Filter(period: period, account: _account),
    );
  }

  void _openCategory(CategoryRingSlice slice, String kind) {
    final p = _cachedPeriod;
    if (p == null) return;
    context.go(
      '/history',
      extra: Filter(
        period: p,
        account: _account,
        kind: kind,
        ids: slice.ids,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final b = s.book!;
    final now = dateOnly(DateTime.now());
    _ensureProjections(b, now);

    return ListView(
      // Base 8dp grid; bottom clearance >= 100dp for floating capsule.
      padding: EdgeInsets.fromLTRB(
        context.gutter,
        context.gutter,
        context.gutter,
        100,
      ),
      children: [
        Text('Insights', style: context.type.headlineSmall),
        const SizedBox(height: 16),
        choices(
          const {0: 'This cycle', 1: 'Last cycle', 2: 'Last 7d'},
          _mode,
          (i) => setState(() => _mode = i),
        ),
        const SizedBox(height: 16),
        pick(
          'Account',
          _account ?? '',
          {'': 'All accounts', for (final a in b.accounts) a.id: a.name},
          (v) => setState(() => _account = v.isEmpty ? null : v),
        ),
        const SizedBox(height: 8),
        DailyTrendCard(
          session: s,
          trend: _cachedDaily!,
          trendMode: _dailyTrendMode,
          onTrendModeChanged: (m) => setState(() => _dailyTrendMode = m),
          onTapDay: _openDay,
        ),
        CycleTrendCard(
          session: s,
          series: _cachedCycles!,
          chartStyle: _cycleChartStyle,
          trendMode: _cycleTrendMode,
          onChartStyleChanged: (st) => setState(() => _cycleChartStyle = st),
          onTrendModeChanged: (m) => setState(() => _cycleTrendMode = m),
          onLoadOlder: () => setState(() => _cycleCount += 6),
          onTapCycle: _openCycle,
        ),
        CategoryRingCard(
          session: s,
          expenseRing: _cachedExpenseRing!,
          incomeRing: _cachedIncomeRing!,
          activeKind: _ringKind,
          onKindChanged: (k) => setState(() => _ringKind = k),
          onTapCategory: _openCategory,
        ),
        SpendingHeatmapCard(
          session: s,
          series: _cachedHeatmap!,
          onLoadOlder: () => setState(() => _monthCount += 3),
          onTapDay: _openDay,
        ),
      ],
    );
  }
}
