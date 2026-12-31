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

Future<void> _mount(WidgetTester tester, LedgerDb db) async {
  final session = Session(db: db);
  await tester.runAsync(session.start);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sessionProvider.overrideWith((_) => session)],
      child: const SpendApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.pumpAndSettle();
  await tester.tap(control);
  await tester.pumpAndSettle();
}

Future<void> _openSettings(WidgetTester tester) async {
  await _tap(tester, find.byTooltip('Local tools'));
  await _tap(tester, find.widgetWithText(ListTile, 'Settings'));
}

Future<void> _openProfile(WidgetTester tester) =>
    _tap(tester, find.widgetWithText(ListTile, 'Profile & Accounts'));

Future<void> _save(WidgetTester tester, String label, {Finder? error}) async {
  final control = find.widgetWithText(FilledButton, label);
  await tester.runAsync(() => tester.tap(control));
  final timer = Stopwatch()..start();
  bool waiting() =>
      error == null ? control.evaluate().isNotEmpty : error.evaluate().isEmpty;
  while (waiting() && timer.elapsed < const Duration(seconds: 5)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
  expect(error ?? control, error == null ? findsNothing : findsOneWidget);
}

Finder _landingProfileIcon(IconData icon) => find.descendant(
  of: find.widgetWithText(ListTile, 'Profile & Accounts'),
  matching: find.byIcon(icon),
);

void main() {
  testWidgets('Saved profile updates Settings and survives a ledger restart', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final directory = Directory.systemTemp.createTempSync('mindful-profile-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/ledger.sqlite');
    final db = LedgerDb(NativeDatabase(file));
    try {
      await tester.runAsync(() => db.setup('Test Bank', 'bank', 0, 1));
      await _mount(tester, db);
      await _openSettings(tester);
      await _openProfile(tester);
      await _tap(tester, find.text('Edit profile'));
      await tester.enterText(find.byType(TextFormField), '  Test Profile  ');
      await tester.pumpAndSettle();
      await _tap(tester, find.widgetWithText(ChoiceChip, 'Leaf'));
      await _save(tester, 'Save profile');
      await _tap(tester, find.byTooltip('Back'));
      expect(find.text('Test Profile'), findsOneWidget);
      expect(_landingProfileIcon(Icons.spa_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
    }

    final reopened = LedgerDb(NativeDatabase(file));
    addTearDown(reopened.close);
    await _mount(tester, reopened);
    await _openSettings(tester);
    expect(find.text('Test Profile'), findsOneWidget);
    expect(_landingProfileIcon(Icons.spa_outlined), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Profile accounts can add, set a default and archive safely', (
    tester,
  ) async {
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db.setup('Test Bank', 'bank', 0, 1);
      final ledger = await db.load();
      await db.save(
        Entry(
          id: newId(),
          kind: 'purchase',
          date: DateTime.now(),
          accountId: ledger.accounts.single.id,
          amount: 500,
          merchant: 'Test Groceries',
          lines: [Line(ledger.categories.first.id, 500)],
        ),
      );
    });
    await _mount(tester, db);
    await _openSettings(tester);
    await _openProfile(tester);
    await _tap(tester, find.text('Add account'));
    await tester.enterText(find.byType(TextFormField).first, 'Test Cash');
    await _tap(tester, find.widgetWithText(ChoiceChip, 'Cash'));
    await tester.enterText(find.byType(TextFormField).last, '125.50');
    await tester.pumpAndSettle();
    await _save(tester, 'Save account');
    expect(find.text('₹125.50 · cash'), findsOneWidget);

    await _tap(tester, find.widgetWithText(ListTile, 'Test Cash'));
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'Default for Quick Add'),
          )
          .contentPadding,
      EdgeInsets.zero,
    );
    await _tap(
      tester,
      find.widgetWithText(SwitchListTile, 'Default for Quick Add'),
    );
    await _save(tester, 'Save account');
    expect(find.text('₹125.50 · cash · Default'), findsOneWidget);

    await _tap(tester, find.widgetWithText(ListTile, 'Test Bank'));
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'Archive'),
          )
          .contentPadding,
      EdgeInsets.zero,
    );
    await tester.enterText(find.byType(TextFormField).first, 'Archived Bank');
    await _tap(tester, find.widgetWithText(SwitchListTile, 'Archive'));
    await _save(tester, 'Save account');
    expect(find.text('Archived Bank'), findsOneWidget);
    expect(find.textContaining('bank · Archived'), findsOneWidget);

    for (var back = 0; back < 3; back++) {
      await _tap(tester, find.byTooltip('Back'));
    }
    await _tap(tester, find.byTooltip('Add transaction'));
    expect(find.text('Test Cash'), findsOneWidget);
    await _tap(tester, find.byTooltip('Close'));

    await _tap(tester, find.byTooltip('History'));
    expect(find.text('Test Groceries'), findsOneWidget);
    expect(find.textContaining('Archived Bank ·'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Profile cancellation, the name limit and imported icon fallback',
    (tester) async {
      final db = LedgerDb(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.runAsync(() async {
        await db.setup('Test Bank', 'bank', 0, 1);
        await db.preferences({
          'profile_display_name': 'Imported Name',
          'profile_icon_id': 'unknown',
        });
      });
      await _mount(tester, db);
      await _openSettings(tester);
      expect(_landingProfileIcon(Icons.person_outline), findsOneWidget);
      await _openProfile(tester);
      await _tap(tester, find.text('Edit profile'));
      final displayName = find.byType(TextFormField);
      await tester.enterText(displayName, 'x' * 41);
      await tester.pumpAndSettle();
      final saveButton = find.widgetWithText(FilledButton, 'Save profile');
      expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);
      expect(find.text('Use 40 characters or fewer.'), findsOneWidget);
      await tester.enterText(displayName, ' ${'x' * 40} ');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);
      await _tap(tester, find.widgetWithText(ChoiceChip, 'Star'));
      await _tap(tester, find.byTooltip('Close'));
      await _tap(tester, find.widgetWithText(FilledButton, 'Discard'));
      await _tap(tester, find.byTooltip('Back'));
      expect(find.text('Imported Name'), findsOneWidget);
      expect(_landingProfileIcon(Icons.person_outline), findsOneWidget);

      await _openProfile(tester);
      await _tap(tester, find.text('Edit profile'));
      await tester.enterText(displayName, '');
      await tester.pumpAndSettle();
      await _save(tester, 'Save profile');
      await _tap(tester, find.byTooltip('Back'));
      expect(find.text('Local profile'), findsOneWidget);
      expect(_landingProfileIcon(Icons.person_outline), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('A rejected icon save preserves both saved profile values', (
    tester,
  ) async {
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db.setup('Test Bank', 'bank', 0, 1);
      await db.preferences({
        'profile_display_name': 'Original Name',
        'profile_icon_id': 'leaf',
      });
      await db.customStatement("""
        CREATE TRIGGER reject_profile_icon BEFORE UPDATE ON app_preferences
        WHEN NEW.key = 'profile_icon_id'
        BEGIN SELECT RAISE(ABORT, 'Test save failure'); END;
      """);
    });
    await _mount(tester, db);
    await _openSettings(tester);
    await _openProfile(tester);
    await _tap(tester, find.text('Edit profile'));
    await tester.enterText(find.byType(TextFormField), 'Unsaved Name');
    await _tap(tester, find.widgetWithText(ChoiceChip, 'Star'));
    final editorError = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('Could not save. Check the details and try again.'),
    );
    await _save(tester, 'Save profile', error: editorError);
    expect(editorError.hitTestable(), findsOneWidget);
    await _tap(tester, find.byTooltip('Close'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Discard'));
    await tester.pumpWidget(const SizedBox());

    await _mount(tester, db);
    await _openSettings(tester);
    expect(find.text('Original Name'), findsOneWidget);
    expect(_landingProfileIcon(Icons.spa_outlined), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Activity rows use 20dp radius and tabular figures on amounts',
    (tester) async {
      final db = LedgerDb(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.runAsync(() async {
        await db.setup('Test Bank', 'bank', 0, 1);
        final ledger = await db.load();
        await db.save(
          Entry(
            id: newId(),
            kind: 'purchase',
            date: DateTime.now(),
            accountId: ledger.accounts.single.id,
            amount: 123456,
            merchant: 'Corner Cafe',
            lines: [Line(ledger.categories.first.id, 123456)],
          ),
        );
      });
      await _mount(tester, db);
      await _tap(tester, find.byTooltip('History'));

      final amountText = tester.widget<Text>(
        find.descendant(
          of: find.byType(Activity),
          matching: find.textContaining('1,234.56'),
        ),
      );
      expect(
        amountText.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );

      final rowMaterial = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('Corner Cafe'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(rowMaterial.borderRadius, BorderRadius.circular(20));

      final rowInkWell = tester.widget<InkWell>(
        find
            .ancestor(
              of: find.text('Corner Cafe'),
              matching: find.byType(InkWell),
            )
            .first,
      );
      expect(rowInkWell.borderRadius, BorderRadius.circular(20));
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Category editor uses human-readable icon tooltips and zero Archive padding',
    (tester) async {
      final db = LedgerDb(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.runAsync(() async {
        await db.setup('Test Bank', 'bank', 0, 1);
        await db.category(null, 'Pets Care', 'expense', 'pets');
      });
      await _mount(tester, db);
      await _openSettings(tester);
      await _tap(tester, find.widgetWithText(ListTile, 'General'));
      await _tap(tester, find.widgetWithText(ListTile, 'Edit categories'));
      final petsRow = find.widgetWithText(ListTile, 'Pets Care');
      await tester.scrollUntilVisible(
        petsRow,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await _tap(tester, petsRow);

      expect(find.byTooltip('Shopping basket'), findsOneWidget);
      expect(find.byTooltip('Receipt'), findsOneWidget);
      expect(find.byTooltip('shopping_basket'), findsNothing);
      expect(find.byTooltip('receipt_long'), findsNothing);
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Archive'),
            )
            .contentPadding,
        EdgeInsets.zero,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );
}
