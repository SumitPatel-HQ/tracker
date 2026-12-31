import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/application/session.dart';
import 'package:mindful_spend/domain/budget_charts.dart';
import 'package:mindful_spend/domain/ledger.dart';
import 'package:mindful_spend/domain/report.dart';
import 'package:mindful_spend/features/activity.dart';
import 'package:mindful_spend/features/budget.dart';
import 'package:mindful_spend/features/budget_charts.dart';
import 'package:mindful_spend/theme/sage.dart';

Ledger _sampleLedger({int totalLimit = 90000, int groceriesCap = 40000}) {
  final today = dateOnly(DateTime.now());
  final start = cycleStart(today, 1);
  final prevStart = shiftCycle(start, 1, -1);
  return Ledger(
    anchor: 1,
    accounts: const [
      Account(id: 'bank', name: 'Bank', kind: 'bank', isDefault: true),
      Account(id: 'cash', name: 'Cash', kind: 'cash'),
    ],
    categories: const [
      Category(
        id: 'groceries',
        name: 'Groceries',
        kind: 'expense',
        icon: 'groceries',
      ),
      Category(
        id: 'dining',
        name: 'Dining',
        kind: 'expense',
        icon: 'dining',
      ),
    ],
    cycleLimits: {localDateKey(start): totalLimit},
    categoryCaps: {
      localDateKey(start): {'groceries': groceriesCap},
    },
    entries: [
      Entry(
        id: 'e1',
        kind: 'purchase',
        accountId: 'bank',
        amount: 25000,
        date: start,
        lines: const [Line('groceries', 25000)],
      ),
      Entry(
        id: 'e2',
        kind: 'purchase',
        accountId: 'cash',
        amount: 15000,
        date: start,
        lines: const [Line('dining', 15000)],
      ),
      Entry(
        id: 'e3',
        kind: 'purchase',
        accountId: 'bank',
        amount: 30000,
        date: prevStart,
        lines: const [Line('groceries', 30000)],
      ),
    ],
  );
}

Widget _wrap(Widget child, {Brightness brightness = Brightness.light}) =>
    MaterialApp(
      theme: spendTheme(brightness),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  testWidgets('BudgetPaceChart renders pace, limit, and today marker', (
    tester,
  ) async {
    final s = Session()..book = _sampleLedger();
    final today = DateTime(2026, 4, 4);
    final period = (start: DateTime(2026, 4, 1), end: DateTime(2026, 4, 11));
    final book = Ledger(
      anchor: 1,
      cycleLimits: {localDateKey(period.start): 90000},
      entries: [
        Entry(
          id: 'p1',
          kind: 'purchase',
          accountId: 'bank',
          amount: 45000,
          date: DateTime(2026, 4, 2),
          lines: const [Line('groceries', 45000)],
        ),
      ],
    );
    final pace = BudgetPaceProjection.fromLedger(book, period, today);

    await tester.pumpWidget(
      _wrap(
        BudgetPaceChart(
          session: s,
          projection: pace,
          title: 'Monthly budget',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cycle pace · Monthly budget'), findsOneWidget);
    expect(find.text('Ahead of pace'), findsOneWidget);
    expect(find.text('Spend'), findsOneWidget);
    expect(find.text('Pace'), findsOneWidget);
    expect(find.text('Limit'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);

    final chart = tester.widget<LineChart>(find.byType(LineChart));
    expect(chart.data.lineBarsData.length, 2);
    expect(chart.data.lineBarsData.first.isCurved, isFalse);
    expect(chart.data.extraLinesData.horizontalLines.length, 1);
    expect(chart.data.extraLinesData.verticalLines.length, 1);
  });

  testWidgets('BudgetPaceChart hides limit and pace lines when limit is zero', (
    tester,
  ) async {
    final s = Session()..book = Ledger();
    final period = (start: DateTime(2026, 4, 1), end: DateTime(2026, 4, 11));
    final pace = BudgetPaceProjection.fromLedger(
      Ledger(),
      period,
      DateTime(2026, 4, 4),
    );

    await tester.pumpWidget(
      _wrap(
        BudgetPaceChart(
          session: s,
          projection: pace,
          title: 'Monthly budget',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No limit set'), findsOneWidget);
    expect(find.text('Pace'), findsNothing);
    expect(find.text('Limit'), findsNothing);
    final chart = tester.widget<LineChart>(find.byType(LineChart));
    expect(chart.data.lineBarsData.length, 1);
    expect(chart.data.extraLinesData.horizontalLines, isEmpty);
  });

  testWidgets('Hidden-amounts mode suppresses monetary figures on both charts', (
    tester,
  ) async {
    final book = _sampleLedger();
    final s = Session()
      ..book = book
      ..hidden = true;
    final today = dateOnly(DateTime.now());
    final period = book.cycle(today);
    final pace = BudgetPaceProjection.fromLedger(book, period, today);
    final overlay = BudgetOverlayProjection.fromLedger(book, period, today);

    final semanticsHandle = tester.ensureSemantics();
    await tester.pumpWidget(
      _wrap(
        Column(
          children: [
            BudgetPaceChart(
              session: s,
              projection: pace,
              title: 'Monthly budget',
            ),
            BudgetOverlayChart(
              session: s,
              projection: overlay,
              title: 'Monthly budget',
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LineChart), findsNothing);
    expect(find.text('Show amounts to see your pace chart.'), findsOneWidget);
    expect(find.text('Show amounts to see your cycle overlay.'), findsOneWidget);
    expect(find.textContaining('₹'), findsNothing);
    semanticsHandle.dispose();
  });

  testWidgets('BudgetPaceChart and BudgetOverlayChart handle tap drill-down', (
    tester,
  ) async {
    final book = _sampleLedger();
    final s = Session()..book = book;
    final today = DateTime(2026, 4, 4);
    final period = (start: DateTime(2026, 4, 1), end: DateTime(2026, 4, 11));
    final pace = BudgetPaceProjection.fromLedger(
      book,
      period,
      today,
      accountId: 'cash',
      categoryId: 'groceries',
      limitOverride: 40000,
    );
    final overlay = BudgetOverlayProjection.fromLedger(
      book,
      period,
      today,
      accountId: 'cash',
      categoryId: 'groceries',
      pastCycleCount: 1,
    );

    Filter? tappedPace;
    Filter? tappedOverlay;

    await tester.pumpWidget(
      _wrap(
        Column(
          children: [
            BudgetPaceChart(
              session: s,
              projection: pace,
              title: 'Groceries',
              onTapDay: (f) => tappedPace = f,
            ),
            BudgetOverlayChart(
              session: s,
              projection: overlay,
              title: 'Groceries',
              onTapFilter: (f) => tappedOverlay = f,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final paceChart = tester.widget<LineChart>(find.byType(LineChart).first);
    paceChart.data.lineTouchData.touchCallback!(
      FlTapUpEvent(TapUpDetails(kind: PointerDeviceKind.touch)),
      LineTouchResponse(
        touchLocation: Offset.zero,
        touchChartCoordinate: Offset.zero,
        lineBarSpots: [
          TouchLineBarSpot(
            paceChart.data.lineBarsData.first,
            0,
            paceChart.data.lineBarsData.first.spots[1],
            1,
          ),
        ],
      ),
    );
    expect(tappedPace, isNotNull);
    expect(tappedPace!.account, 'cash');
    expect(tappedPace!.ids, {'groceries'});
    expect(tappedPace!.period!.start, DateTime(2026, 4, 2));
    expect(tappedPace!.period!.end, DateTime(2026, 4, 3));

    final overlayChart = tester.widget<LineChart>(find.byType(LineChart).last);
    final pastBar = overlayChart.data.lineBarsData.first;
    overlayChart.data.lineTouchData.touchCallback!(
      FlTapUpEvent(TapUpDetails(kind: PointerDeviceKind.touch)),
      LineTouchResponse(
        touchLocation: Offset.zero,
        touchChartCoordinate: Offset.zero,
        lineBarSpots: [
          TouchLineBarSpot(pastBar, 0, pastBar.spots.first, 0),
        ],
      ),
    );
    expect(tappedOverlay, isNotNull);
    expect(tappedOverlay!.account, 'cash');
    expect(tappedOverlay!.ids, {'groceries'});
    expect(tappedOverlay!.period, overlay.curves.first.period);
  });

  testWidgets('Budget screen toggles category series and fits 320dp at 2.0x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final s = Session()..book = _sampleLedger();
    await tester.pumpWidget(
      MaterialApp(
        theme: spendTheme(Brightness.light),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2.0),
          ),
          child: child!,
        ),
        home: Scaffold(body: Budget(s)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cycle pace · Monthly budget'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cycle overlay · Monthly budget'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Cycle overlay · Monthly budget'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.widgetWithText(ChoiceChip, 'Groceries'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Groceries'));
    await tester.pumpAndSettle();

    expect(find.text('Cycle pace · Groceries'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cycle overlay · Groceries'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Cycle overlay · Groceries'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Clear selection by tapping 'Total budget'
    await tester.scrollUntilVisible(
      find.widgetWithText(ChoiceChip, 'Total budget'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Total budget'));
    await tester.pumpAndSettle();

    expect(find.text('Cycle pace · Monthly budget'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
