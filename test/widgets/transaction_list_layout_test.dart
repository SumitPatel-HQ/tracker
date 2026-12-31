import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/app/spend.dart';
import 'package:mindful_spend/application/session.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';
import 'package:mindful_spend/domain/ledger.dart';
import 'package:mindful_spend/features/activity.dart';
import 'package:mindful_spend/features/transaction_list_settings.dart';

Future<void> _mount(WidgetTester tester, Session session) async {
  await tester.runAsync(session.start);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sessionProvider.overrideWith((_) => session)],
      child: const SpendApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openTransactionLayoutSettings(WidgetTester tester) async {
  await _tap(tester, find.byTooltip('Local tools'));
  await _tap(tester, find.text('Settings'));
  final row = find.widgetWithText(ListTile, 'Transaction list & layout');
  await tester.scrollUntilVisible(
    row,
    140,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await _tap(tester, row);
}

Future<void> _openHistory(WidgetTester tester) async {
  await _tap(tester, find.byTooltip('History'));
}

Future<void> _save(
  WidgetTester tester,
  Finder control,
  bool Function() done,
) async {
  if (control.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      control,
      180,
      scrollable: find.descendant(
        of: find.byType(ListView).last,
        matching: find.byType(Scrollable),
      ).first,
    );
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(control);
  await tester.runAsync(() => tester.tap(control));
  final timer = Stopwatch()..start();
  while (!done() && timer.elapsed < const Duration(seconds: 5)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

bool _chipSelected(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

SwitchListTile _switchFor(WidgetTester tester, String title) =>
    tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, title),
    );

Future<(String accountId, String cashId, String groceriesId, String homeId)>
_seedLedger(LedgerDb db) async {
  await db.setup('Bank Main', 'bank', 500000, 1);
  await db.account(null, 'Cash Wallet', 'cash');
  final initial = await db.load();
  final bankId = initial.accounts.firstWhere((a) => a.name == 'Bank Main').id;
  final cashId = initial.accounts.firstWhere((a) => a.name == 'Cash Wallet').id;
  final groceriesId = initial.categories
      .firstWhere((c) => c.kind == 'expense' && c.name == 'Groceries')
      .id;
  final homeId = initial.categories
      .firstWhere((c) => c.kind == 'expense' && c.name != 'Groceries')
      .id;
  final today = DateTime.now();

  await db.save(
    Entry(
      id: newId(),
      kind: 'purchase',
      date: today,
      accountId: bankId,
      amount: 125000,
      merchant: 'Corner Mart',
      note: 'Weekly veggies and soap',
      lines: [
        Line(groceriesId, 85000),
        Line(homeId, 40000),
      ],
    ),
  );
  await db.save(
    Entry(
      id: newId(),
      kind: 'transfer',
      date: today,
      accountId: bankId,
      toId: cashId,
      amount: 50000,
      note: 'ATM withdrawal',
    ),
  );
  return (bankId, cashId, groceriesId, homeId);
}

void main() {
  test('TransactionListLayout.fromPrefs uses safe defaults for invalid data', () {
    final empty = TransactionListLayout.fromPrefs(const {});
    expect(empty.density, TransactionListDensity.standard);
    expect(empty.showAccount, isTrue);
    expect(empty.showDailyTotal, isTrue);
    expect(empty.showRowActions, isFalse);

    final invalid = TransactionListLayout.fromPrefs(const {
      historyRowDensityKey: 'compact-invalid',
      historyShowAccountKey: 'maybe',
      historyShowDailyTotalKey: '1',
      historyShowRowActionsKey: 'yes',
    });
    expect(invalid.density, TransactionListDensity.standard);
    expect(invalid.showAccount, isTrue);
    expect(invalid.showDailyTotal, isTrue);
    expect(invalid.showRowActions, isFalse);

    final enabled = TransactionListLayout.fromPrefs(const {
      historyRowDensityKey: 'detailed',
      historyShowAccountKey: 'false',
      historyShowDailyTotalKey: 'false',
      historyShowRowActionsKey: 'true',
    });
    expect(enabled.density, TransactionListDensity.detailed);
    expect(enabled.showAccount, isFalse);
    expect(enabled.showDailyTotal, isFalse);
    expect(enabled.showRowActions, isTrue);
  });

  testWidgets(
    'Layout preferences survive restart and visibly affect History',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync('mindful-layout-');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/ledger.sqlite');

      final db = LedgerDb(NativeDatabase(file));
      try {
        await tester.runAsync(() => _seedLedger(db));
        await _mount(tester, Session(db: db));

        // Default Standard History: account & daily subtotal visible,
        // note, split count and row actions hidden; transfer excluded from spend.
        await _openHistory(tester);
        expect(find.text('Corner Mart'), findsOneWidget);
        expect(find.textContaining('Bank Main'), findsAtLeastNWidgets(1));
        expect(find.text('Spent ₹1,250.00'), findsOneWidget);
        expect(find.text('Weekly veggies and soap'), findsNothing);
        expect(find.textContaining('2 splits'), findsNothing);
        expect(find.widgetWithText(TextButton, 'Edit'), findsNothing);
        expect(find.widgetWithText(TextButton, 'Delete'), findsNothing);

        // Configure Detailed + hide account + hide daily total + show actions.
        await _openTransactionLayoutSettings(tester);
        expect(find.text('Fresh Mart'), findsNWidgets(2));
        expect(find.text('Weekly produce and pantry'), findsOneWidget);
        expect(find.textContaining('2 splits'), findsOneWidget);

        await _save(
          tester,
          find.widgetWithText(ChoiceChip, 'Detailed'),
          () => _chipSelected(tester, 'Detailed'),
        );
        await _save(
          tester,
          find.widgetWithText(SwitchListTile, 'Show account label'),
          () => !_switchFor(tester, 'Show account label').value,
        );
        await _save(
          tester,
          find.widgetWithText(SwitchListTile, 'Show daily spending total'),
          () => !_switchFor(tester, 'Show daily spending total').value,
        );
        await _save(
          tester,
          find.widgetWithText(SwitchListTile, 'Show row actions'),
          () => _switchFor(tester, 'Show row actions').value,
        );
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(db.close);
      }

      // Reopen DB to prove cold restart persistence.
      final reopened = LedgerDb(NativeDatabase(file));
      addTearDown(reopened.close);
      await _mount(tester, Session(db: reopened));
      await _openHistory(tester);

      expect(find.text('Weekly veggies and soap'), findsOneWidget);
      expect(find.textContaining('2 splits'), findsOneWidget);
      expect(find.text('Spent ₹1,250.00'), findsNothing);
      final martRow = find.ancestor(
        of: find.text('Corner Mart'),
        matching: find.byType(Activity),
      );
      expect(
        find.descendant(of: martRow, matching: find.textContaining('Bank Main')),
        findsNothing,
      );
      expect(
        find.descendant(of: martRow, matching: find.text('Edit')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: martRow, matching: find.text('Delete')),
        findsOneWidget,
      );

      // Hidden account label stays accessible in the details sheet.
      await _tap(tester, find.text('Corner Mart'));
      expect(find.textContaining('Expense · Bank Main'), findsOneWidget);
      expect(find.text('Edit transaction'), findsOneWidget);
      expect(find.text('Delete transaction'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Category-filtered split uses matched allocation and respects hidden mask',
    (tester) async {
      final db = LedgerDb(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.runAsync(() async {
        await _seedLedger(db);
        await db.preferences({
          historyRowDensityKey: 'detailed',
          historyShowAccountKey: 'true',
          historyShowDailyTotalKey: 'true',
          historyShowRowActionsKey: 'false',
        });
      });
      final session = Session(db: db);
      await _mount(tester, session);
      await _openHistory(tester);

      // Filter by Groceries (850.00 of 1,250.00 split).
      await _tap(tester, find.text('Category'));
      await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Groceries').last);
      await tester.pumpAndSettle();
      await _tap(tester, find.text('Show results'));

      expect(find.text('Spent ₹850.00'), findsOneWidget);
      expect(find.text('₹850.00'), findsOneWidget);
      expect(find.text('of ₹1,250.00 receipt'), findsOneWidget);

      // Hide amounts masks daily total, matched amount and full receipt amount.
      await _tap(tester, find.byTooltip('Hide amounts'));
      expect(find.text('Spent ••••'), findsOneWidget);
      expect(find.text('of •••• receipt'), findsOneWidget);
      expect(find.text('Spent ₹850.00'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Delete and Undo work from both details and visible row actions', (
    tester,
  ) async {
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await _seedLedger(db);
      await db.preferences({historyShowRowActionsKey: 'true'});
    });
    final session = Session(db: db);
    await _mount(tester, session);
    await _openHistory(tester);

    final martRow = find.ancestor(
      of: find.text('Corner Mart'),
      matching: find.byType(Activity),
    );

    // 1. Delete + Undo from visible row action.
    await _tap(
      tester,
      find.descendant(of: martRow, matching: find.text('Delete')),
    );
    expect(find.text('Transaction deleted'), findsOneWidget);
    expect(find.text('Corner Mart'), findsNothing);
    await _tap(tester, find.text('Undo'));
    expect(find.text('Corner Mart'), findsOneWidget);

    // 2. Delete + Undo from details sheet.
    await _tap(tester, find.text('Corner Mart'));
    await _tap(tester, find.text('Delete transaction'));
    expect(find.text('Transaction deleted'), findsOneWidget);
    expect(find.text('Corner Mart'), findsNothing);
    await _tap(tester, find.text('Undo'));
    expect(find.text('Corner Mart'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Failed layout save shows error and keeps prior choice', (
    tester,
  ) async {
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await _seedLedger(db);
      await db.preferences({historyRowDensityKey: 'standard'});
      await db.customStatement("""
        CREATE TRIGGER reject_layout_update BEFORE UPDATE ON app_preferences
        WHEN NEW.key = '$historyRowDensityKey'
        BEGIN SELECT RAISE(ABORT, 'Test layout save failure'); END;
      """);
    });
    await _mount(tester, Session(db: db));
    await _openTransactionLayoutSettings(tester);

    final error = find.text('Could not save this preference.');
    await _save(
      tester,
      find.widgetWithText(ChoiceChip, 'Detailed'),
      () => error.evaluate().isNotEmpty,
    );
    expect(error, findsOneWidget);
    expect(_chipSelected(tester, 'Standard'), isTrue);
    expect(_chipSelected(tester, 'Detailed'), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Compact 320dp 2.0x dark mode renders without exceptions', (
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
      await _seedLedger(db);
      await db.preferences({
        historyRowDensityKey: 'detailed',
        historyShowAccountKey: 'true',
        historyShowDailyTotalKey: 'true',
        historyShowRowActionsKey: 'true',
      });
    });
    await _mount(tester, Session(db: db));
    await _openHistory(tester);
    expect(tester.takeException(), isNull);

    await _openTransactionLayoutSettings(tester);
    expect(find.text('Row style'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Preview inherits user date and number format preferences', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await _seedLedger(db);
      await db.preferences({
        'calendar_date_format': 'iso',
        'number_grouping': 'international',
        'percent_precision': '2',
      });
    });
    await _mount(tester, Session(db: db));
    await _openTransactionLayoutSettings(tester);

    expect(find.text('2026-12-15'), findsWidgets);
    expect(find.text('15 Dec 2026'), findsNothing);

    final previewActivity = tester.widget<Activity>(
      find.byType(Activity).first,
    );
    expect(previewActivity.s.show(12345678), '₹123,456.78');
    expect(previewActivity.s.showPercent(1, 3), '33.33%');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Activity without layout keeps default Home row behavior', (
    tester,
  ) async {
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await _seedLedger(db);
      await db.preferences({
        historyRowDensityKey: 'detailed',
        historyShowAccountKey: 'false',
        historyShowRowActionsKey: 'true',
      });
    });
    final session = Session(db: db);
    await tester.runAsync(session.start);
    final entry = session.book!.entries.firstWhere(
      (e) => e.merchant == 'Corner Mart',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Activity(session, entry)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Bank Main'), findsOneWidget);
    expect(find.text('Weekly veggies and soap'), findsNothing);
    expect(find.textContaining('2 splits'), findsNothing);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Delete'), findsNothing);
  });
}
