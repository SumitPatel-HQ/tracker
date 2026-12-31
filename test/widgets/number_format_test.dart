import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/app/spend.dart';
import 'package:mindful_spend/application/session.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';
import 'package:mindful_spend/domain/ledger.dart';
import 'package:mindful_spend/features/format.dart';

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
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openNumberFormatSettings(WidgetTester tester) async {
  await _tap(tester, find.byTooltip('Local tools'));
  await _tap(tester, find.text('Settings'));
  final row = find.widgetWithText(ListTile, 'Number format');
  await tester.scrollUntilVisible(
    row,
    140,
    scrollable: find.byType(Scrollable).last,
  );
  await _tap(tester, row);
}

Future<void> _save(
  WidgetTester tester,
  Finder control,
  bool Function() done,
) async {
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

Future<void> _seedLedger(LedgerDb db) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final cycleStart = DateTime(now.year, now.month, 1);
  await db.setup('Bank Main', 'bank', 50000000, 1);
  final book = await db.load();
  final bankId = book.accounts.single.id;
  final groceriesId = book.categories
      .firstWhere((c) => c.kind == 'expense' && c.name == 'Groceries')
      .id;
  await db.budget(cycleStart, 30000000, {groceriesId: 30000000});
  await db.save(
    Entry(
      id: 'nf-expense-1',
      kind: 'purchase',
      date: today,
      accountId: bankId,
      amount: 12345678,
      merchant: 'Big Bazaar',
      lines: [Line(groceriesId, 12345678)],
    ),
  );
}

void main() {
  testWidgets(
    'Number format choices show examples, survive restart, and affect Home & Budget',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync('mindful-numfmt-');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/ledger.sqlite');

      final db = LedgerDb(NativeDatabase(file));
      try {
        await tester.runAsync(() => _seedLedger(db));
        final session = Session(db: db);
        await _mount(tester, session);

        // Default: Indian grouping & 0 decimal percent precision.
        expect(find.text('₹1,23,456.78'), findsOneWidget);
        expect(find.textContaining('41% used'), findsOneWidget);

        await _openNumberFormatSettings(tester);
        expect(find.text('₹1,23,456.78'), findsAtLeastNWidgets(2));
        expect(find.text('₹123,456.78'), findsOneWidget);
        expect(find.text('67%'), findsAtLeastNWidgets(2));

        await _save(
          tester,
          find.widgetWithText(ChoiceChip, 'International'),
          () => _chipSelected(tester, 'International'),
        );
        await _save(
          tester,
          find.widgetWithText(ChoiceChip, '2 places'),
          () => _chipSelected(tester, '2 places'),
        );
        expect(find.text('66.67%'), findsAtLeastNWidgets(2));
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(db.close);
      }

      // Cold restart: reopen DB from disk.
      final reopened = LedgerDb(NativeDatabase(file));
      addTearDown(reopened.close);
      final restarted = Session(db: reopened);
      await _mount(tester, restarted);

      expect(find.text('₹123,456.78'), findsOneWidget);
      expect(find.textContaining('41.15% used'), findsOneWidget);

      // Accounting invariants stay identical.
      final b = restarted.book!;
      expect(b.owned, 50000000 - 12345678);
      final status = BudgetStatus(79999, 100000);
      expect(status.label, 'On Track');
      expect(
        formatPercentRatio(79999, 100000, decimals: 2),
        '80.00%',
      );
      expect(draftRemaining(10000, const [6000, 4000]), 0);

      // Hidden amounts mask Home and Number format previews.
      await _tap(tester, find.byTooltip('Hide amounts'));
      expect(find.text('₹123,456.78'), findsNothing);
      await _openNumberFormatSettings(tester);
      expect(find.text('Amounts are currently hidden.'), findsOneWidget);
      expect(find.text('••••'), findsAtLeastNWidgets(4));
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Failed number format save retains the saved choice', (
    tester,
  ) async {
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await _seedLedger(db);
      await db.preferences({
        numberGroupingKey: 'indian',
        percentPrecisionKey: '0',
      });
      await db.customStatement("""
        CREATE TRIGGER reject_grouping_update BEFORE UPDATE ON app_preferences
        WHEN NEW.key = '$numberGroupingKey'
        BEGIN SELECT RAISE(ABORT, 'Test save failure'); END;
      """);
    });
    await _mount(tester, Session(db: db));
    await _openNumberFormatSettings(tester);

    final error = find.text('Could not save this preference.');
    await _save(
      tester,
      find.widgetWithText(ChoiceChip, 'International'),
      () => error.evaluate().isNotEmpty,
    );
    expect(error, findsOneWidget);
    expect(_chipSelected(tester, 'Indian'), isTrue);
    expect(_chipSelected(tester, 'International'), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Number format renders cleanly at 320dp 2.0x in dark mode', (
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
    await tester.runAsync(() => _seedLedger(db));
    await _mount(tester, Session(db: db));
    await _openNumberFormatSettings(tester);
    expect(find.text('INR digit grouping'), findsOneWidget);
    final largeAmount = find.text('₹98,76,54,321.09');
    await tester.scrollUntilVisible(
      largeAmount,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(largeAmount, findsOneWidget);
    final largeRect = tester.getRect(largeAmount);
    final panelRect = tester.getRect(
      find
          .ancestor(of: largeAmount, matching: find.byType(Container))
          .first,
    );
    expect(largeRect.right, lessThanOrEqualTo(panelRect.right));
    expect(tester.getSize(largeAmount).height, lessThan(60));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
