import 'package:drift/native.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mindful_spend/application/session.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';
import 'package:mindful_spend/domain/ledger.dart';
import 'package:mindful_spend/domain/report.dart';
import 'package:mindful_spend/features/activity.dart';
import 'package:mindful_spend/features/insights.dart';
import 'package:mindful_spend/features/insights/category_ring_card.dart';
import 'package:mindful_spend/features/insights/cycle_trend_card.dart';
import 'package:mindful_spend/features/insights/daily_trend_card.dart';
import 'package:mindful_spend/features/insights/spending_heatmap_card.dart';
import 'package:mindful_spend/theme/sage.dart';

void main() {
  Future<(LedgerDb, Session, Map<String, String>)> seededSession({
    bool empty = false,
  }) async {
    final db = LedgerDb(NativeDatabase.memory());
    await db.setup('Bank', 'bank', 0, 1);
    await db.account(null, 'Cash', 'cash');
    var book = await db.load();
    final bankId = book.accounts.firstWhere((a) => a.name == 'Bank').id;
    final cashId = book.accounts.firstWhere((a) => a.name == 'Cash').id;
    final catByName = {for (final c in book.categories) c.name: c.id};
    final foodId = catByName['Food & Dining'] ?? catByName['Groceries']!;
    final groceriesId = catByName['Groceries']!;
    final salaryId = catByName['Salary']!;

    if (!empty) {
      final now = dateOnly(DateTime.now());
      final prevMonth = DateTime(now.year, now.month - 1, 5);
      await db.save(
        Entry(
          id: newId(),
          kind: 'income',
          date: now,
          accountId: bankId,
          amount: 100000,
          lines: [Line(salaryId, 100000)],
        ),
      );
      await db.save(
        Entry(
          id: newId(),
          kind: 'purchase',
          date: now,
          accountId: bankId,
          amount: 25000,
          lines: [Line(foodId, 25000)],
        ),
      );
      await db.save(
        Entry(
          id: newId(),
          kind: 'purchase',
          date: now,
          accountId: cashId,
          amount: 15000,
          lines: [Line(groceriesId, 15000)],
        ),
      );
      await db.save(
        Entry(
          id: newId(),
          kind: 'purchase',
          date: prevMonth,
          accountId: bankId,
          amount: 30000,
          lines: [Line(foodId, 30000)],
        ),
      );
    }

    final session = Session(db: db);
    await session.start();
    return (db, session, {'salary': salaryId, 'food': foodId});
  }

  Widget wrapRouter(Session session, ValueChanged<Filter?> onHistory) {
    final router = GoRouter(
      initialLocation: '/insights',
      routes: [
        GoRoute(
          path: '/insights',
          builder: (_, _) => Scaffold(body: Insights(session)),
        ),
        GoRoute(
          path: '/history',
          builder: (_, state) {
            onHistory(state.extra as Filter?);
            return const Scaffold(body: Text('HISTORY_DEST'));
          },
        ),
      ],
    );
    return ProviderScope(
      overrides: [sessionProvider.overrideWith((_) => session)],
      child: MaterialApp.router(
        theme: spendTheme(Brightness.light),
        routerConfig: router,
      ),
    );
  }

  testWidgets(
    'Insights switches line/bars, cumulative/per-period, expense/income ring, and loads older data',
    (t) async {
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      late LedgerDb db;
      late Session session;
      late Map<String, String> ids;
      await t.runAsync(() async {
        final triple = await seededSession();
        db = triple.$1;
        session = triple.$2;
        ids = triple.$3;
      });
      addTearDown(() => t.runAsync(db.close));

      Filter? capturedFilter;
      await t.pumpWidget(wrapRouter(session, (f) => capturedFilter = f));
      await t.pumpAndSettle();

      // Cycle trend defaults to 6 cycles line chart
      expect(find.text('Last 6 budget cycles'), findsOneWidget);
      expect(find.byType(LineChart), findsWidgets);

      // Toggle cycle trend to Bars
      await t.ensureVisible(find.text('Bars'));
      await t.tap(find.text('Bars'));
      await t.pumpAndSettle();
      expect(find.byType(BarChart), findsOneWidget);

      // Load older cycles expands 6 -> 12
      await t.ensureVisible(find.text('Load older cycles'));
      await t.tap(find.text('Load older cycles'));
      await t.pumpAndSettle();
      expect(find.text('Last 12 budget cycles'), findsOneWidget);

      // Switch Category ring to Income and verify percentage row
      await t.ensureVisible(find.text('Income').last);
      await t.tap(find.text('Income').last);
      await t.pumpAndSettle();
      expect(find.text('Salary'), findsOneWidget);
      expect(find.textContaining('100%'), findsOneWidget);

      final verticalScroll = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      );

      // Load older months expands heatmap from 3 to 6 months
      await t.scrollUntilVisible(
        find.text('Load older months'),
        300,
        scrollable: verticalScroll,
      );
      await t.ensureVisible(find.text('Load older months'));
      await t.pumpAndSettle();
      await t.tap(find.text('Load older months'));
      await t.pumpAndSettle();
      final heatmap = t.widget<SpendingHeatmapCard>(
        find.byType(SpendingHeatmapCard),
      );
      expect(heatmap.series.months.length, 6);

      // Scroll back up to Category ring, tap row to highlight, then chevron to drill down
      await t.scrollUntilVisible(
        find.text('Salary'),
        -300,
        scrollable: verticalScroll,
      );
      await t.ensureVisible(find.text('Salary'));
      await t.pumpAndSettle();
      await t.tap(find.text('Salary'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('View Salary in History'));
      await t.pumpAndSettle();

      expect(find.text('HISTORY_DEST'), findsOneWidget);
      expect(capturedFilter?.kind, 'income');
      expect(capturedFilter?.ids, {ids['salary']});
    },
  );

  testWidgets(
    'Hidden-amounts mode hides monetary values across all Insights cards',
    (t) async {
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      late LedgerDb db;
      late Session session;
      await t.runAsync(() async {
        final triple = await seededSession();
        db = triple.$1;
        session = triple.$2;
      });
      addTearDown(() => t.runAsync(db.close));

      session.toggle();
      await t.pumpWidget(wrapRouter(session, (_) {}));
      await t.pumpAndSettle();

      expect(find.textContaining('₹'), findsNothing);
      expect(find.byType(LineChart), findsNothing);
      expect(find.byType(BarChart), findsNothing);
      expect(find.byType(PieChart), findsNothing);
      expect(find.text('Show amounts to see your charts.'), findsOneWidget);
    },
  );

  testWidgets(
    'Empty ledger renders calm empty states at 320dp and 2.0x text scale',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      late LedgerDb db;
      late Session session;
      await t.runAsync(() async {
        final triple = await seededSession(empty: true);
        db = triple.$1;
        session = triple.$2;
      });
      addTearDown(() => t.runAsync(db.close));

      await t.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2.0),
          ),
          child: wrapRouter(session, (_) {}),
        ),
      );
      await t.pumpAndSettle();

      expect(t.takeException(), isNull);
      expect(find.byType(DailyTrendCard), findsOneWidget);
      expect(find.text('No activity in this period.'), findsOneWidget);

      await t.scrollUntilVisible(
        find.text('No activity across these cycles yet.'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(CycleTrendCard), findsOneWidget);
      expect(find.text('No activity across these cycles yet.'), findsOneWidget);

      await t.scrollUntilVisible(
        find.text('No spending in this period.'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(CategoryRingCard), findsOneWidget);
      expect(find.text('No spending in this period.'), findsOneWidget);

      await t.scrollUntilVisible(
        find.byType(SpendingHeatmapCard),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(SpendingHeatmapCard), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
