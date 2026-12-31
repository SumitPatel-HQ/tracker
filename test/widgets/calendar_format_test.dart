import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/app/spend.dart';
import 'package:mindful_spend/application/session.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';
import 'package:mindful_spend/domain/insights_report.dart';
import 'package:mindful_spend/domain/ledger.dart';
import 'package:mindful_spend/domain/report.dart';
import 'package:mindful_spend/features/insights/spending_heatmap_card.dart';
import 'package:mindful_spend/theme/sage.dart';

String _iso(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String _short(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

Future<Session> _mount(WidgetTester tester, LedgerDb db) async {
  final session = Session(db: db);
  await tester.runAsync(session.start);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sessionProvider.overrideWith((_) => session)],
      child: const SpendApp(),
    ),
  );
  await tester.pumpAndSettle();
  return session;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _persist(
  WidgetTester tester,
  Finder control,
  bool Function() completed,
) async {
  await tester.ensureVisible(control);
  await tester.pumpAndSettle();
  await tester.runAsync(() => tester.tap(control));
  final timer = Stopwatch()..start();
  while (!completed() && timer.elapsed < const Duration(seconds: 5)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
  expect(completed(), isTrue);
}

Finder _chip(String label) => find.widgetWithText(ChoiceChip, label);

bool _selected(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(_chip(label)).selected;

Future<void> _openCalendarSettings(WidgetTester tester) async {
  await _tap(tester, find.byTooltip('Local tools'));
  await _tap(tester, find.text('Settings'));
  final row = find.widgetWithText(ListTile, 'Calendar Format');
  await tester.scrollUntilVisible(
    row,
    140,
    scrollable: find.byType(Scrollable).first,
  );
  await _tap(tester, row);
}

Future<void> _backHome(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await _tap(tester, find.byTooltip('Back'));
  }
}

Future<void> _seedLedger(LedgerDb db) async {
  await db.setup('Test Bank', 'bank', 0, 1);
  final book = await db.load();
  final groceries = book.categories
      .firstWhere((c) => c.name == 'Groceries')
      .id;
  final account = book.accounts.single.id;
  await db.budget(DateTime(2024, 2, 1), 12345678, {groceries: 19999});
  await db.budget(DateTime(2024, 3, 1), 87654321, {groceries: 11111});
  await db.save(
    Entry(
      id: 'leap-entry',
      kind: 'purchase',
      date: DateTime(2024, 2, 29),
      accountId: account,
      amount: 1000,
      merchant: 'Leap purchase',
      lines: [Line(groceries, 1000)],
    ),
  );
  await db.save(
    Entry(
      id: 'boundary-entry',
      kind: 'purchase',
      date: DateTime(2024, 3, 1),
      accountId: account,
      amount: 2000,
      merchant: 'Boundary purchase',
      lines: [Line(groceries, 2000)],
    ),
  );
}

void main() {
  testWidgets('ISO, typed and Sunday survive restart without moving dates', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1050);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final directory = Directory.systemTemp.createTempSync('mindful-cal-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/ledger.sqlite');
    final db = LedgerDb(NativeDatabase(file));
    late Session session;
    late int febLimitBefore;
    late int marCategoryCapBefore;
    try {
      await tester.runAsync(() => _seedLedger(db));
      session = await _mount(tester, db);
      final book = session.book!;
      febLimitBefore = book.limit(DateTime(2024, 2, 1));
      marCategoryCapBefore = book.limit(
        DateTime(2024, 3, 1),
        book.categories.firstWhere((c) => c.name == 'Groceries').id,
      );
      expect(febLimitBefore, 12345678);

      await _openCalendarSettings(tester);
      expect(find.text('2 Jan 2026'), findsOneWidget);
      await tester.scrollUntilVisible(
      _chip('Short · 2 Jan 2026'),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    expect(_selected(tester, 'Short · 2 Jan 2026'), isTrue);
      expect(_selected(tester, 'Calendar'), isTrue);
      expect(_selected(tester, 'Default'), isTrue);
      await _backHome(tester);

      await _tap(tester, find.byTooltip('History'));
      expect(find.text('29 Feb 2024'), findsOneWidget);
      expect(find.text('1 Mar 2024'), findsOneWidget);
      await _tap(tester, find.byTooltip('Home'));

      await _openCalendarSettings(tester);
      await _persist(
        tester,
        _chip('ISO · 2026-01-02'),
        () => _selected(tester, 'ISO · 2026-01-02'),
      );
      expect(find.text('2026-01-02'), findsWidgets);
      await _persist(tester, _chip('Typed'), () => _selected(tester, 'Typed'));
      await _persist(
        tester,
        _chip('Sunday'),
        () => _selected(tester, 'Sunday'),
      );
      await _backHome(tester);

      await _tap(tester, find.byTooltip('History'));
      expect(find.text('2024-02-29'), findsOneWidget);
      expect(find.text('2024-03-01'), findsOneWidget);
      // Stored dates and the February/March budgets are untouched.
      final stored = {
        for (final e in session.book!.entries)
          e.id: (e.date.year, e.date.month, e.date.day, e.amount),
      };
      expect(stored['leap-entry'], (2024, 2, 29, 1000));
      expect(stored['boundary-entry'], (2024, 3, 1, 2000));
      expect(session.book!.limit(DateTime(2024, 2, 1)), febLimitBefore);
      expect(
        session.book!.limit(
          DateTime(2024, 3, 1),
          session.book!.categories
              .firstWhere((c) => c.name == 'Groceries')
              .id,
        ),
        marCategoryCapBefore,
      );
      await _tap(tester, find.byTooltip('Budget'));
      final today = dateOnly(DateTime.now());
      final cycle = session.book!.cycle(today);
      expect(
        find.text(
          '${_iso(cycle.start)} – '
          '${_iso(cycle.end.subtract(const Duration(days: 1)))}',
        ),
        findsOneWidget,
      );
      await _tap(tester, find.byTooltip('Home'));

      // Typed picker entry follows its en-US hint and stores a leap day.
      await _tap(tester, find.byTooltip('Add transaction'));
      await _tap(tester, find.text('More'));
      await _tap(tester, find.byIcon(Icons.calendar_today_outlined));
      expect(find.byType(InputDatePickerFormField), findsOneWidget);
      expect(find.text('mm/dd/yyyy'), findsOneWidget);
      expect(find.byType(CalendarDatePicker), findsNothing);
      final typedField = find.descendant(
        of: find.byType(InputDatePickerFormField),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(typedField, '02/29/2024');
      await tester.pumpAndSettle();
      await _tap(tester, find.text('OK'));
      expect(find.text('2024-02-29'), findsWidgets);
      final amountField = find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == 'Amount',
      );
      await tester.enterText(amountField, '12.34');
      await _tap(tester, find.text('Groceries').first);
      await _persist(
        tester,
        find.widgetWithText(FilledButton, 'Save'),
        () => find.text('Quick Add').evaluate().isEmpty,
      );
      final saved = session.book!.entries.firstWhere(
        (e) => e.amount == 1234,
      );
      expect((saved.date.year, saved.date.month, saved.date.day), (
        2024,
        2,
        29,
      ));
      await tester.pumpWidget(const SizedBox());
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
    }

    final reopened = LedgerDb(NativeDatabase(file));
    addTearDown(reopened.close);
    await _mount(tester, reopened);
    await _openCalendarSettings(tester);
    expect(_selected(tester, 'ISO · 2026-01-02'), isTrue);
    expect(_selected(tester, 'Typed'), isTrue);
    expect(_selected(tester, 'Sunday'), isTrue);
    expect(find.text('2026-01-02'), findsWidgets);
    await _backHome(tester);
    await _tap(tester, find.byTooltip('History'));
    expect(find.text('2024-02-29'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Calendar picker opens a Monday-first grid', (tester) async {
    tester.view.physicalSize = const Size(430, 1050);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db.setup('Test Bank', 'bank', 0, 1);
      await db.preferences({
        'calendar_date_picker_entry_mode': 'calendar',
        'calendar_first_weekday': 'monday',
      });
    });
    await _mount(tester, db);
    await _tap(tester, find.byTooltip('Add transaction'));
    await _tap(tester, find.text('More'));
    await _tap(tester, find.byIcon(Icons.calendar_today_outlined));
    expect(find.byType(CalendarDatePicker), findsOneWidget);
    expect(find.text('mm/dd/yyyy'), findsNothing);
    final picker = find.byType(CalendarDatePicker);
    final mondayHeader = find.descendant(
      of: picker,
      matching: find.text('M'),
    );
    final saturdayHeader = find.descendant(
      of: picker,
      matching: find.text('S'),
    );
    expect(mondayHeader, findsOneWidget);
    expect(
      tester.getTopLeft(mondayHeader).dx,
      lessThan(tester.getTopLeft(saturdayHeader.first).dx),
    );
    final day15 = find.descendant(
      of: picker,
      matching: find.text('15'),
    );
    await tester.tap(day15.first);
    await tester.pumpAndSettle();
    await _tap(tester, find.text('OK'));
    final now = DateTime.now();
    expect(
      find.text(_short(DateTime(now.year, now.month, 15))),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Invalid prefs use defaults and a rejected save keeps them', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db.setup('Test Bank', 'bank', 0, 1);
      await db.preferences({
        'calendar_date_format': 'bogus',
        'calendar_date_picker_entry_mode': 'bogus',
        'calendar_first_weekday': 'bogus',
      });
      await db.customStatement("""
        CREATE TRIGGER reject_calendar_format BEFORE UPDATE ON app_preferences
        WHEN NEW.key = 'calendar_date_format'
        BEGIN SELECT RAISE(ABORT, 'Test save failure'); END;
      """);
    });
    await _mount(tester, db);
    await _openCalendarSettings(tester);
    await tester.scrollUntilVisible(
      _chip('Short · 2 Jan 2026'),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    expect(_selected(tester, 'Short · 2 Jan 2026'), isTrue);
    await tester.scrollUntilVisible(
      _chip('Calendar'),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    expect(_selected(tester, 'Calendar'), isTrue);
    await tester.scrollUntilVisible(
      _chip('Default'),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    expect(_selected(tester, 'Default'), isTrue);
    await tester.scrollUntilVisible(
      find.text('2 Jan 2026'),
      -140,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('2 Jan 2026'), findsOneWidget);
    final error = find.text('Could not save this preference.');
    await _persist(
      tester,
      _chip('ISO · 2026-01-02'),
      () => error.evaluate().isNotEmpty,
    );
    await tester.scrollUntilVisible(
      _chip('Short · 2 Jan 2026'),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    expect(_selected(tester, 'Short · 2 Jan 2026'), isTrue);
    await tester.scrollUntilVisible(
      find.text('2 Jan 2026'),
      -140,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('2 Jan 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Backup last-backup label uses the ISO format', (tester) async {
    tester.view.physicalSize = const Size(390, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db.setup('Test Bank', 'bank', 0, 1);
      await db.preferences({
        'calendar_date_format': 'iso',
        'last_backup_at_utc': '2026-01-02T12:00:00.000Z',
      });
    });
    await _mount(tester, db);
    await _tap(tester, find.byTooltip('Local tools'));
    await _tap(tester, find.text('Settings'));
    final row = find.widgetWithText(ListTile, 'Data & Backup');
    await tester.scrollUntilVisible(
      row,
      140,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(tester, row);
    expect(find.text('Last backup · 2026-01-02'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Transaction list preview header uses the ISO format', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db.setup('Test Bank', 'bank', 0, 1);
      await db.preferences({'calendar_date_format': 'iso'});
    });
    await _mount(tester, db);
    await _tap(tester, find.byTooltip('Local tools'));
    await _tap(tester, find.text('Settings'));
    final row = find.widgetWithText(ListTile, 'Transaction list & layout');
    await tester.scrollUntilVisible(
      row,
      140,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(tester, row);
    expect(find.text('2026-12-15'), findsWidgets);
    expect(find.text('15 Dec 2026'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Heatmap grid follows Sunday and ISO labels at 320dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ledger = Ledger(
      accounts: const [Account(id: 'a1', name: 'Test Bank', kind: 'bank')],
      categories: const [
        Category(
          id: 'c1',
          name: 'Groceries',
          kind: 'expense',
          icon: 'shopping_basket',
        ),
      ],
      entries: [
        Entry(
          id: 'leap',
          kind: 'purchase',
          date: DateTime(2024, 2, 29),
          accountId: 'a1',
          amount: 1000,
          merchant: 'Leap purchase',
          lines: const [Line('c1', 1000)],
        ),
      ],
      prefs: const {
        'calendar_date_format': 'iso',
        'calendar_first_weekday': 'sunday',
      },
    );
    final session = Session()..book = ledger;
    final series = HeatmapSeries.build(
      ledger,
      DateTime(2024, 3, 10),
      monthCount: 2,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: spendTheme(Brightness.light),
        home: Scaffold(
          body: ListView(
            children: [
              SpendingHeatmapCard(
                session: session,
                series: series,
                onLoadOlder: () {},
                onTapDay: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2024-02'), findsOneWidget);
    expect(
      find.bySemanticsLabel('2024-02-29, spent ₹10.00'),
      findsOneWidget,
    );
    final sunday = find.bySemanticsLabel('Sunday');
    final monday = find.bySemanticsLabel('Monday');
    expect(sunday, findsWidgets);
    expect(monday, findsWidgets);
    expect(
      tester.getTopLeft(sunday.first).dx,
      lessThan(tester.getTopLeft(monday.first).dx),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
