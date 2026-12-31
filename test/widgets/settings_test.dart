import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/app/spend.dart';
import 'package:mindful_spend/application/session.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';
import 'package:mindful_spend/domain/ledger.dart';
import 'package:mindful_spend/platform/vault.dart';

class _UnavailableVault extends Vault {
  @override
  Future<LedgerDb> open() async => throw StateError('Test ledger unavailable');
}

class _DeviceAuth implements VaultAuthDriver {
  bool accepted = false;

  @override
  Future<bool> authenticate({required String reason}) async => accepted;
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
  await tester.pumpAndSettle();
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

Future<void> _openGeneral(WidgetTester tester) async {
  await _openSettings(tester);
  await _tap(tester, find.widgetWithText(ListTile, 'General'));
}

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

    for (final (row, content) in [
      ('General', 'English'),
      ('Appearance', 'Compact layout'),
      ('Data & Backup', 'Choose backup'),
      ('About', 'Current application version'),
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
      if (row == 'General') {
        final language = find.widgetWithText(ListTile, 'Language');
        expect(tester.widget<ListTile>(language).onTap, isNull);
        expect(find.text('Reset ledger'), findsNothing);
        await _tap(tester, find.text('Edit categories'));
        expect(find.text('Categories'), findsOneWidget);
        await _tap(tester, find.byTooltip('Back'));
        expect(find.text('General'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await _tap(tester, find.byTooltip('Back'));
      expect(find.text('Settings'), findsOneWidget);
    }

    final currency = find.widgetWithText(ListTile, 'Currency');
    await tester.scrollUntilVisible(
      currency,
      140,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Set once'), findsOneWidget);
    expect(
      find.descendant(of: currency, matching: find.text('Indian rupee (INR)')),
      findsOneWidget,
    );
    expect(tester.widget<ListTile>(currency).onTap, isNull);

    await _tap(tester, find.byTooltip('Back'));
    expect(find.text('Accounts'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Cycle confirmation preserves INR budgets through month end', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync('mindful-cycle-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/ledger.sqlite');
    final oldStart = DateTime(2024, 2, 28);
    final newStart = DateTime(2024, 2, 29);
    final db = LedgerDb(NativeDatabase(file));
    final session = Session(db: db);
    late String groceries;
    try {
      await tester.runAsync(() async {
        await db.setup('Test Bank', 'bank', 0, 28);
        groceries = (await db.load()).categories
            .firstWhere((category) => category.name == 'Groceries')
            .id;
        await db.budget(oldStart, 12345678, {groceries: 19999});
        await db.customStatement("""
          CREATE TRIGGER reject_cycle_day_30 BEFORE UPDATE ON ledgers
          WHEN NEW.cycle_anchor_day = 30
          BEGIN SELECT RAISE(ABORT, 'Test cycle save failure'); END;
        """);
      });
      await _mount(tester, session);
      await _openGeneral(tester);

      Future<void> selectDay(String day) async {
        await _tap(tester, find.text('28'));
        await _tap(tester, find.text(day).last);
        expect(find.text('Change cycle day?'), findsOneWidget);
      }

      await selectDay('31');
      await _tap(tester, find.text('Cancel'));
      expect(find.text('28'), findsOneWidget);
      expect(session.book!.limit(oldStart), 12345678);
      expect(session.book!.limit(newStart), 0);

      await selectDay('30');
      final saveError = find.text('Could not save this preference.');
      await _save(
        tester,
        find.text('Change'),
        () => saveError.evaluate().isNotEmpty,
      );
      expect(saveError, findsOneWidget);
      expect(find.text('28'), findsOneWidget);
      expect((await tester.runAsync(db.load))!.limit(oldStart), 12345678);

      await selectDay('31');
      await _save(
        tester,
        find.text('Change'),
        () => session.book!.anchor == 31,
      );
      expect(find.text('31'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
    }

    final reopened = LedgerDb(NativeDatabase(file));
    addTearDown(reopened.close);
    final restarted = Session(db: reopened);
    await _mount(tester, restarted);
    await _openGeneral(tester);
    expect(find.text('31'), findsOneWidget);
    expect(restarted.book!.limit(oldStart), 0);
    expect(restarted.book!.limit(newStart), 12345678);
    expect(restarted.book!.limit(newStart, groceries), 19999);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Privacy changes require authentication and persist on restart', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync('mindful-privacy-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/ledger.sqlite');
    final device = _DeviceAuth();
    final vault = Vault(authDriver: device);
    final db = LedgerDb(NativeDatabase(file));
    final session = Session(db: db, vault: vault);
    final lock = find.widgetWithText(SwitchListTile, 'App lock');
    final hide = find.widgetWithText(SwitchListTile, 'Hide amounts on launch');
    bool enabled(Finder control) =>
        tester.widget<SwitchListTile>(control).value;
    try {
      await tester.runAsync(() => db.setup('Test Bank', 'bank', 30000, 1));
      await _mount(tester, session);
      await _openGeneral(tester);
      expect(enabled(lock), isFalse);
      expect(find.text('Lock after'), findsNothing);

      await _tap(tester, lock);
      expect(find.textContaining('Authentication cancelled'), findsOneWidget);
      expect(enabled(lock), isFalse);
      expect(find.text('Lock after'), findsNothing);

      device.accepted = true;
      await _save(tester, lock, () => enabled(lock));
      var current = 'Immediately';
      for (final (label, delay) in [
        ('30 seconds', AppLockDelay.thirtySeconds),
        ('5 minutes', AppLockDelay.fiveMinutes),
        ('Immediately', AppLockDelay.immediate),
        ('1 minute', AppLockDelay.oneMinute),
      ]) {
        await _tap(tester, find.text(current));
        await _save(
          tester,
          find.text(label).last,
          () => session.lockDelay == delay,
        );
        expect(find.text(label), findsOneWidget);
        current = label;
      }
      await _save(tester, hide, () => enabled(hide));
    } finally {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
    }

    final reopened = LedgerDb(NativeDatabase(file));
    addTearDown(reopened.close);
    await _mount(tester, Session(db: reopened, vault: vault));
    expect(find.text('Mindful Spend is locked'), findsOneWidget);
    await _tap(tester, find.text('Unlock'));
    expect(find.byTooltip('Show amounts'), findsOneWidget);
    await _openGeneral(tester);
    expect(enabled(hide), isTrue);
    expect(enabled(lock), isTrue);
    expect(find.text('1 minute'), findsOneWidget);
    device.accepted = false;
    await _tap(tester, lock);
    expect(find.textContaining('Authentication cancelled'), findsOneWidget);
    expect(enabled(lock), isTrue);
    device.accepted = true;
    await _save(tester, lock, () => !enabled(lock));
    expect(find.text('Lock after'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Category changes survive reopening and archive preserves History',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync(
        'mindful-categories-',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/ledger.sqlite');
      final db = LedgerDb(NativeDatabase(file));
      final dining = find.widgetWithText(ListTile, 'Dining');
      final groceries = find.widgetWithText(ListTile, 'Groceries');
      final transport = find.widgetWithText(ListTile, 'Transport');
      bool above(Finder first, Finder second) =>
          tester.getTopLeft(first).dy < tester.getTopLeft(second).dy;
      final renamed = find.widgetWithText(ListTile, 'Travel');
      final created = find.widgetWithText(ListTile, 'Consulting');
      try {
        await tester.runAsync(() async {
          await db.setup('Test Bank', 'bank', 0, 1);
          final book = await db.load();
          final id = book.categories
              .firstWhere((c) => c.name == 'Transport')
              .id;
          final now = DateTime.now();
          await db.save(
            Entry(
              id: 'transport-receipt',
              kind: 'purchase',
              date: DateTime(now.year, now.month, now.day),
              accountId: book.accounts.single.id,
              amount: 1299,
              lines: [Line(id, 1299)],
            ),
          );
        });
        await _mount(tester, Session(db: db));
        await _openGeneral(tester);
        await _tap(tester, find.text('Edit categories'));
        expect(above(groceries, dining), isTrue);
        await _save(
          tester,
          find.byTooltip('Move Dining up'),
          () => above(dining, groceries),
        );
        expect(above(dining, groceries), isTrue);

        await _tap(tester, transport);
        await tester.enterText(find.byType(TextField), 'Travel');
        await _tap(tester, find.text('Archive'));
        await _save(
          tester,
          find.text('Save category'),
          () => renamed.evaluate().isNotEmpty,
        );

        await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add category').hitTestable());
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Consulting');
        await _tap(tester, find.widgetWithText(ChoiceChip, 'Income'));
        await _save(
          tester,
          find.text('Save category'),
          () => created.evaluate().isNotEmpty,
        );
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(db.close);
      }

      final reopened = LedgerDb(NativeDatabase(file));
      addTearDown(reopened.close);
      await _mount(tester, Session(db: reopened));
      await _openGeneral(tester);
      await _tap(tester, find.text('Edit categories'));
      expect(above(dining, groceries), isTrue);
      expect(
        find.descendant(of: renamed, matching: find.text('Archived')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: created, matching: find.text('income')),
        findsOneWidget,
      );

      for (var i = 0; i < 4; i++) {
        await _tap(tester, find.byTooltip('Back'));
      }
      await _tap(tester, find.byTooltip('History'));
      expect(find.text('Travel'), findsOneWidget);
      expect(find.text('-₹12.99'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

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
