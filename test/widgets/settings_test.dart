import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/app/spend.dart';
import 'package:mindful_spend/application/session.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';
import 'package:mindful_spend/platform/vault.dart';

class _UnavailableVault extends Vault {
  @override
  Future<LedgerDb> open() async => throw StateError('Test ledger unavailable');
}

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

Future<void> _openSettings(WidgetTester tester) async {
  await _tap(tester, find.byTooltip('Local tools'));
  await _tap(tester, find.text('Settings'));
}

Future<void> _save(
  WidgetTester tester,
  Finder control,
  bool Function() savedOrRejected,
) async {
  await tester.runAsync(() => tester.tap(control));
  final timer = Stopwatch()..start();
  while (!savedOrRejected() && timer.elapsed < const Duration(seconds: 5)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

bool _selectedTheme(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

void main() {
  testWidgets('Tools opens grouped Settings and Back returns to Tools', (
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
    await tester.runAsync(() => db.setup('Test Bank', 'bank', 0, 1));
    await _mount(tester, Session(db: db));
    await _openSettings(tester);

    expect(find.text('Local profile'), findsOneWidget);
    expect(find.text('Transactions'), findsNothing);
    expect(find.text('Set once'), findsNothing);

    for (final (row, content) in [
      ('General', 'Hide amounts on launch'),
      ('Appearance', 'Compact layout'),
      ('Data & Backup', 'Choose backup'),
      ('About', 'Open-source licenses'),
    ]) {
      final destination = find.widgetWithText(ListTile, row);
      await tester.scrollUntilVisible(
        destination,
        140,
        scrollable: find.byType(Scrollable).first,
      );
      await _tap(tester, destination);
      await tester.scrollUntilVisible(
        find.text(content),
        140,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(content), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _tap(tester, find.byTooltip('Back'));
      expect(find.text('Settings'), findsOneWidget);
    }

    await _tap(tester, find.byTooltip('Back'));
    expect(find.text('Accounts'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Legacy preferences load and a saved theme survives restart', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync('mindful-settings-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/ledger.sqlite');
    final db = LedgerDb(NativeDatabase(file));
    try {
      await tester.runAsync(() async {
        await db.setup('Test Bank', 'bank', 0, 1);
        await db.preferences({'theme_mode': 'light', 'compact': 'true'});
      });
      await _mount(tester, Session(db: db));
      await _openSettings(tester);
      await _tap(tester, find.widgetWithText(ListTile, 'Appearance'));

      expect(_selectedTheme(tester, 'Light'), isTrue);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      await _save(
        tester,
        find.widgetWithText(ChoiceChip, 'Dark'),
        () => _selectedTheme(tester, 'Dark'),
      );
      expect(_selectedTheme(tester, 'Dark'), isTrue);
      expect(
        Theme.of(tester.element(find.text('Theme'))).brightness,
        Brightness.dark,
      );
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
    }

    final reopened = LedgerDb(NativeDatabase(file));
    addTearDown(reopened.close);
    await _mount(tester, Session(db: reopened));
    await _openSettings(tester);
    await _tap(tester, find.widgetWithText(ListTile, 'Appearance'));
    expect(_selectedTheme(tester, 'Dark'), isTrue);
    expect(
      Theme.of(tester.element(find.text('Theme'))).brightness,
      Brightness.dark,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('A rejected preference write retains the saved theme', (
    tester,
  ) async {
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db.setup('Test Bank', 'bank', 0, 1);
      await db.preferences({'theme_mode': 'light'});
      await db.customStatement("""
        CREATE TRIGGER reject_theme_update BEFORE UPDATE ON app_preferences
        WHEN NEW.key = 'theme_mode'
        BEGIN SELECT RAISE(ABORT, 'Test save failure'); END;
      """);
    });
    await _mount(tester, Session(db: db));
    await _openSettings(tester);
    await _tap(tester, find.widgetWithText(ListTile, 'Appearance'));
    final saveError = find.text('Could not save this preference.');
    await _save(
      tester,
      find.widgetWithText(ChoiceChip, 'Dark'),
      () => saveError.evaluate().isNotEmpty,
    );

    expect(saveError, findsOneWidget);
    expect(_selectedTheme(tester, 'Light'), isTrue);
    expect(_selectedTheme(tester, 'Dark'), isFalse);
    expect(
      Theme.of(tester.element(find.text('Theme'))).brightness,
      Brightness.light,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('First run can open recovery and return to onboarding', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await _mount(tester, Session(db: db));
    final recovery = find.text('Restore a backup');
    await tester.scrollUntilVisible(
      recovery,
      140,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(tester, recovery);
    expect(find.text('Choose backup'), findsOneWidget);
    expect(find.text('Save encrypted backup'), findsNothing);
    await _tap(tester, find.byTooltip('Back'));
    expect(find.text('Start tracking'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Ledger-open failure can open recovery and return to Retry', (
    tester,
  ) async {
    await _mount(tester, Session(vault: _UnavailableVault()));
    await _tap(tester, find.text('Restore from backup'));
    expect(find.text('Choose backup'), findsOneWidget);
    expect(find.text('Save encrypted backup'), findsNothing);
    await _tap(tester, find.byTooltip('Back'));
    expect(find.text('Retry'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
