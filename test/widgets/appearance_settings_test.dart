import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/app/spend.dart';
import 'package:mindful_spend/application/session.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';
import 'package:mindful_spend/features/common.dart' show SheetFrame;
import 'package:mindful_spend/theme/sage.dart';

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

Future<void> _openAppearance(WidgetTester tester) async {
  await _tap(tester, find.byTooltip('Local tools'));
  await _tap(tester, find.widgetWithText(ListTile, 'Settings'));
  await _tap(tester, find.widgetWithText(ListTile, 'Appearance'));
}

Future<void> _save(
  WidgetTester tester,
  Finder control,
  bool Function() settled,
) async {
  await tester.ensureVisible(control);
  await tester.pumpAndSettle();
  await tester.runAsync(() => tester.tap(control));
  final timer = Stopwatch()..start();
  while (!settled() && timer.elapsed < const Duration(seconds: 5)) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

bool _selectedTheme(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

bool _compactToggle(WidgetTester tester) =>
    tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;

void main() {
  testWidgets(
    'Unset or invalid theme_mode defaults to System and follows device brightness',
    (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      final db = LedgerDb(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.runAsync(() async {
        await db.setup('Test Bank', 'bank', 0, 1);
        await db.preferences({'theme_mode': 'invalid-mode'});
      });

      await _mount(tester, Session(db: db));
      await _openAppearance(tester);

      expect(_selectedTheme(tester, 'System'), isTrue);
      expect(_selectedTheme(tester, 'Light'), isFalse);
      expect(_selectedTheme(tester, 'Dark'), isFalse);
      expect(
        Theme.of(tester.element(find.text('Theme'))).brightness,
        Brightness.light,
      );

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(_selectedTheme(tester, 'System'), isTrue);
      expect(
        Theme.of(tester.element(find.text('Theme'))).brightness,
        Brightness.dark,
      );

      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.text('Theme'))).brightness,
        Brightness.light,
      );

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Explicit Light and Dark override device brightness with Sage palette and survive restart',
    (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      final directory = Directory.systemTemp.createTempSync('mindful-appear-');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/ledger.sqlite');
      final db = LedgerDb(NativeDatabase(file));

      try {
        await tester.runAsync(() => db.setup('Test Bank', 'bank', 0, 1));
        await _mount(tester, Session(db: db));
        await _openAppearance(tester);

        // Explicit Light overrides dark device brightness.
        await _save(
          tester,
          find.widgetWithText(ChoiceChip, 'Light'),
          () => _selectedTheme(tester, 'Light'),
        );
        final lightColors = Theme.of(
          tester.element(find.text('Theme')),
        ).colorScheme;
        expect(lightColors.brightness, Brightness.light);
        expect(lightColors.primary, const Color(0xff4d6450));
        expect(lightColors.surface, const Color(0xfff4fcf0));
        expect(lightColors.onSurface, const Color(0xff161d17));
        expect(lightColors.surfaceContainerLow, const Color(0xffeef6eb));

        // Explicit Dark overrides light device brightness.
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
        await tester.pumpAndSettle();
        await _save(
          tester,
          find.widgetWithText(ChoiceChip, 'Dark'),
          () => _selectedTheme(tester, 'Dark'),
        );
        final darkColors = Theme.of(
          tester.element(find.text('Theme')),
        ).colorScheme;
        expect(darkColors.brightness, Brightness.dark);
        expect(darkColors.primary, const Color(0xff8fa891));
        expect(darkColors.surface, const Color(0xff141914));
        expect(darkColors.onSurface, const Color(0xffe4ebe4));
        expect(darkColors.surfaceContainerLow, const Color(0xff1d241e));
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(db.close);
      }

      // Reopen DB to verify persistence across restart.
      final reopened = LedgerDb(NativeDatabase(file));
      addTearDown(reopened.close);
      await _mount(tester, Session(db: reopened));
      await _openAppearance(tester);

      expect(_selectedTheme(tester, 'Dark'), isTrue);
      expect(
        Theme.of(tester.element(find.text('Theme'))).brightness,
        Brightness.dark,
      );

      // Switch back to System and verify it follows the light device again.
      await _save(
        tester,
        find.widgetWithText(ChoiceChip, 'System'),
        () => _selectedTheme(tester, 'System'),
      );
      expect(
        Theme.of(tester.element(find.text('Theme'))).brightness,
        Brightness.light,
      );

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Compact layout toggles live app-wide density and survives restart',
    (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final directory = Directory.systemTemp.createTempSync('mindful-compact-');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/ledger.sqlite');
      final db = LedgerDb(NativeDatabase(file));

      try {
        await tester.runAsync(() => db.setup('Test Bank', 'bank', 0, 1));
        await _mount(tester, Session(db: db));
        await _openAppearance(tester);

        expect(_compactToggle(tester), isFalse);
        expect(tester.element(find.text('Theme')).narrow, isFalse);
        expect(tester.element(find.text('Theme')).gutter, 24);

        await _save(
          tester,
          find.byType(SwitchListTile),
          () => _compactToggle(tester),
        );
        expect(_compactToggle(tester), isTrue);
        expect(tester.element(find.text('Theme')).narrow, isTrue);
        expect(tester.element(find.text('Theme')).gutter, 16);

        // Verify compact density applies app-wide after navigating back.
        await _tap(tester, find.byTooltip('Back'));
        expect(tester.element(find.text('Settings')).narrow, isTrue);
        expect(tester.element(find.text('Settings')).gutter, 16);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(db.close);
      }

      // Reopen DB to verify compact persists across restart.
      final reopened = LedgerDb(NativeDatabase(file));
      addTearDown(reopened.close);
      await _mount(tester, Session(db: reopened));
      await _openAppearance(tester);
      expect(_compactToggle(tester), isTrue);
      expect(tester.element(find.text('Theme')).narrow, isTrue);
      expect(tester.element(find.text('Theme')).gutter, 16);

      // Toggle off and verify live reset.
      await _save(
        tester,
        find.byType(SwitchListTile),
        () => !_compactToggle(tester),
      );
      expect(_compactToggle(tester), isFalse);
      expect(tester.element(find.text('Theme')).narrow, isFalse);
      expect(tester.element(find.text('Theme')).gutter, 24);

      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('A rejected theme_mode write retains the saved theme', (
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
        BEGIN SELECT RAISE(ABORT, 'Test theme save failure'); END;
      """);
    });

    await _mount(tester, Session(db: db));
    await _openAppearance(tester);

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

  testWidgets('A rejected compact write retains the saved density', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = LedgerDb(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.runAsync(() async {
      await db.setup('Test Bank', 'bank', 0, 1);
      await db.preferences({'compact': 'false'});
      await db.customStatement("""
        CREATE TRIGGER reject_compact_update BEFORE UPDATE ON app_preferences
        WHEN NEW.key = 'compact'
        BEGIN SELECT RAISE(ABORT, 'Test compact save failure'); END;
      """);
    });

    await _mount(tester, Session(db: db));
    await _openAppearance(tester);

    final saveError = find.text('Could not save this preference.');
    await _save(
      tester,
      find.byType(SwitchListTile),
      () => saveError.evaluate().isNotEmpty,
    );

    expect(saveError, findsOneWidget);
    expect(_compactToggle(tester), isFalse);
    expect(tester.element(find.text('Theme')).narrow, isFalse);
    expect(tester.element(find.text('Theme')).gutter, 24);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Appearance renders both palettes without overflow at 320dp and 2x text scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final db = LedgerDb(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.runAsync(() async {
        await db.setup('Test Bank', 'bank', 0, 1);
        await db.preferences({'theme_mode': 'light', 'compact': 'true'});
      });

      final semantics = tester.ensureSemantics();
      try {
        await _mount(tester, Session(db: db));
        await _openAppearance(tester);

        // Light + compact accessibility checks.
        expect(tester.takeException(), isNull);
        expect(_selectedTheme(tester, 'Light'), isTrue);
        expect(_compactToggle(tester), isTrue);
        expect(find.bySemanticsLabel('System'), findsOneWidget);
        expect(find.bySemanticsLabel('Light'), findsOneWidget);
        expect(find.bySemanticsLabel('Dark'), findsOneWidget);
        expect(find.bySemanticsLabel('Compact layout'), findsOneWidget);

        // Switch to Dark and verify no overflow.
        await _save(
          tester,
          find.widgetWithText(ChoiceChip, 'Dark'),
          () => _selectedTheme(tester, 'Dark'),
        );
        expect(tester.takeException(), isNull);
        expect(find.bySemanticsLabel('Dark'), findsOneWidget);
        expect(find.bySemanticsLabel('Compact layout'), findsOneWidget);
        expect(
          Theme.of(tester.element(find.text('Theme'))).brightness,
          Brightness.dark,
        );

        await _tap(tester, find.byTooltip('Back'));
        expect(find.text('Settings'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'spendTheme maps titleMedium and bodySmall to bundled fonts and aligns Panel/SheetFrame to 20dp radius',
    (tester) async {
      final db = LedgerDb(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.runAsync(() => db.setup('Test Bank', 'bank', 0, 1));

      await _mount(tester, Session(db: db));
      await _openAppearance(tester);

      final theme = Theme.of(tester.element(find.text('Theme')));
      expect(theme.textTheme.titleMedium?.fontFamily, 'Manrope');
      expect(theme.textTheme.titleMedium?.fontSize, 16);
      expect(theme.textTheme.bodySmall?.fontFamily, 'Hanken Grotesk');
      expect(theme.textTheme.bodySmall?.fontSize, 12);

      // Panel uses 20dp radius.
      final panelContainer = tester.widget<Container>(
        find
            .ancestor(of: find.text('Theme'), matching: find.byType(Container))
            .first,
      );
      final panelDecoration = panelContainer.decoration! as BoxDecoration;
      expect(panelDecoration.borderRadius, BorderRadius.circular(20));

      // SheetFrame uses 20dp top radius.
      final sheetDecorated = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(SheetFrame),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final sheetDecoration = sheetDecorated.decoration as BoxDecoration;
      expect(
        sheetDecoration.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(20)),
      );

      await tester.pumpWidget(const SizedBox());
    },
  );
}
