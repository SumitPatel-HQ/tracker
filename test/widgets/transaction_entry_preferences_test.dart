import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/app/spend.dart';
import 'package:mindful_spend/application/session.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';
import 'package:mindful_spend/domain/ledger.dart';
import 'package:mindful_spend/domain/report.dart';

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

Future<void> _openPreferences(WidgetTester tester) async {
  await _tap(tester, find.byTooltip('Local tools'));
  await _tap(tester, find.text('Settings'));
  final row = find.widgetWithText(ListTile, 'Transaction Entry');
  await tester.scrollUntilVisible(
    row,
    140,
    scrollable: find.byType(Scrollable).first,
  );
  await _tap(tester, row);
}

Finder _chip(String label) => find.widgetWithText(ChoiceChip, label);

bool _selected(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(_chip(label)).selected;

const _showTransfer = 'Show Transfer shortcut';
const _expandMore = 'Expand More for new entries';

Finder _switch(String label) => find.widgetWithText(SwitchListTile, label);

bool _enabled(WidgetTester tester, String label) =>
    tester.widget<SwitchListTile>(_switch(label)).value;

Finder _field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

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

void main() {
  testWidgets('Saved defaults control new Quick Add after restart', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1050);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final directory = Directory.systemTemp.createTempSync('mindful-entry-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/ledger.sqlite');
    final db = LedgerDb(NativeDatabase(file));
    try {
      await tester.runAsync(() async {
        await db.setup('Test Bank', 'bank', 0, 1);
        await db.account(null, 'Test Cash', 'cash');
      });
      await _mount(tester, db);
      await _openPreferences(tester);
      expect(_selected(tester, 'Expense'), isTrue);
      expect(_enabled(tester, _showTransfer), isTrue);
      expect(_enabled(tester, _expandMore), isFalse);
      await _persist(
        tester,
        _chip('Income'),
        () => _selected(tester, 'Income'),
      );
      await _persist(
        tester,
        _switch(_showTransfer),
        () => !_enabled(tester, _showTransfer),
      );
      await _persist(
        tester,
        _switch(_expandMore),
        () => _enabled(tester, _expandMore),
      );
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
    }

    final reopened = LedgerDb(NativeDatabase(file));
    addTearDown(reopened.close);
    final session = await _mount(tester, reopened);
    await _tap(tester, find.byTooltip('Add transaction'));
    expect(_selected(tester, 'Income'), isTrue);
    expect(_field('Note'), findsOneWidget);
    expect(_chip('Transfer'), findsNothing);
    await _tap(tester, _chip('Expense'));
    expect(_selected(tester, 'Expense'), isTrue);
    await tester.enterText(_field('Amount'), '12.34');
    await tester.enterText(_field('Note'), 'Move to cash');
    await _tap(tester, find.byTooltip('More transaction types'));
    await _tap(
      tester,
      find.widgetWithText(CheckedPopupMenuItem<String>, 'Transfer'),
    );
    expect(_chip('Transfer'), findsNothing);
    expect(
      tester.widget<TextField>(_field('Amount')).controller!.text,
      '12.34',
    );

    await _tap(
      tester,
      find.widgetWithText(DropdownButtonFormField<String>, 'To'),
    );
    await _tap(tester, find.text('Test Cash').last);
    await _persist(
      tester,
      find.widgetWithText(FilledButton, 'Save'),
      () => find.text('Quick Add').evaluate().isEmpty,
    );
    final saved = session.book!.entries.single;
    expect(saved.kind, 'transfer');
    expect(saved.amount, 1234);
    expect(saved.note, 'Move to cash');
    expect(session.book!.accountName(saved.toId!), 'Test Cash');

    await _openPreferences(tester);
    await _persist(
      tester,
      _switch(_showTransfer),
      () => _enabled(tester, _showTransfer),
    );
    await _persist(
      tester,
      _switch(_expandMore),
      () => !_enabled(tester, _expandMore),
    );
    for (var back = 0; back < 3; back++) {
      await _tap(tester, find.byTooltip('Back'));
    }
    await _tap(tester, find.byTooltip('Add transaction'));
    expect(_chip('Transfer'), findsOneWidget);
    expect(find.byTooltip('More transaction types'), findsNothing);
    expect(_field('Note'), findsNothing);
    expect(_selected(tester, 'Income'), isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('History keeps the saved expense, details and exact split', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1050);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db.setup('Test Bank', 'bank', 0, 1);
      await db.preferences({
        'transaction_entry_default_kind': 'income',
        'transaction_entry_expand_more': 'true',
      });
      final book = await db.load();
      final groceries = book.categories.firstWhere(
        (c) => c.name == 'Groceries',
      );
      final dining = book.categories.firstWhere((c) => c.name == 'Dining');
      await db.save(
        Entry(
          id: newId(),
          kind: 'purchase',
          date: dateOnly(DateTime.now()),
          accountId: book.accounts.single.id,
          amount: 1001,
          merchant: 'Test split expense',
          note: 'Existing note',
          lines: [Line(groceries.id, 500), Line(dining.id, 501)],
        ),
      );
    });
    final session = await _mount(tester, db);
    await _tap(tester, find.byTooltip('History'));
    await _tap(tester, find.text('Test split expense'));
    await _tap(tester, find.text('Edit transaction'));
    expect(_chip('Income'), findsNothing);
    expect(_field('Note'), findsNothing);
    await _tap(tester, find.text('More'));
    expect(
      tester.widget<TextField>(_field('Note')).controller!.text,
      'Existing note',
    );

    await tester.enterText(_field('Amount'), '10.02');
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Balance split'),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(_field('Amount'), '10.01');
    await tester.pump();
    await _persist(
      tester,
      find.widgetWithText(FilledButton, 'Save'),
      () => find.text('Edit transaction').evaluate().isEmpty,
    );
    final saved = session.book!.entries.single;
    expect(saved.kind, 'purchase');
    expect(saved.lines.map((line) => line.amount), [500, 501]);
    expect(saved.note, 'Existing note');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Entry preferences and the Transfer menu fit at 320dp and 2×', (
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
        'transaction_entry_default_kind': 'transfer',
        'transaction_entry_transfer_shortcut': 'false',
        'transaction_entry_expand_more': 'invalid',
      });
      await db.customStatement("""
        CREATE TRIGGER reject_more_setting BEFORE UPDATE ON app_preferences
        WHEN NEW.key = 'transaction_entry_expand_more'
        BEGIN SELECT RAISE(ABORT, 'Test save failure'); END;
      """);
    });
    await _mount(tester, db);
    await _openPreferences(tester);
    expect(_selected(tester, 'Expense'), isTrue);
    expect(_enabled(tester, _showTransfer), isFalse);
    await tester.scrollUntilVisible(
      _switch(_expandMore),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    final error = find.text('Could not save this preference.');
    await _persist(
      tester,
      _switch(_expandMore),
      () => error.evaluate().isNotEmpty,
    );
    expect(_enabled(tester, _expandMore), isFalse);
    for (var back = 0; back < 3; back++) {
      await _tap(tester, find.byTooltip('Back'));
    }
    await _tap(tester, find.byTooltip('Add transaction'));
    expect(_selected(tester, 'Expense'), isTrue);
    await _tap(tester, find.byTooltip('More transaction types'));
    await _tap(
      tester,
      find.widgetWithText(CheckedPopupMenuItem<String>, 'Transfer'),
    );
    expect(
      find.widgetWithText(DropdownButtonFormField<String>, 'From'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
