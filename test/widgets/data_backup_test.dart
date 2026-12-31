import 'dart:io';

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/features/common.dart';
import 'package:mindful_spend/features/data_backup.dart';
import 'package:mindful_spend/platform/vault.dart';

class _MemoryKeyStore implements VaultKeyStore {
  String? live;
  String? staging;

  @override
  Future<String?> readLiveKey() async => live;

  @override
  Future<void> writeLiveKey(String hexKey) async => live = hexKey;

  @override
  Future<void> deleteLiveKey() async => live = null;

  @override
  Future<String?> readStagingKey() async => staging;

  @override
  Future<void> writeStagingKey(String hexKey) async => staging = hexKey;

  @override
  Future<void> deleteStagingKey() async => staging = null;
}

class _FakeAuthDriver implements VaultAuthDriver {
  bool result = true;
  int calls = 0;

  @override
  Future<bool> authenticate({required String reason}) async {
    calls++;
    return result;
  }
}

class _FakeBackupAdapter implements DataBackupAdapter {
  PickedBackupFile? nextPick;
  Uri? nextSaveUri;
  Uint8List? savedBytes;
  String? savedFileName;
  Uint8List? readBackOverride;
  bool forceNullReadBack = false;
  Object? readBackError;
  bool shareResult = true;
  bool usePlatformReadSavedFile = false;
  int pickCalls = 0;
  int saveCalls = 0;
  int shareCalls = 0;

  @override
  Future<PickedBackupFile?> pickBackup() async {
    pickCalls++;
    return nextPick;
  }

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
  }) async {
    saveCalls++;
    savedFileName = fileName;
    savedBytes = Uint8List.fromList(bytes);
    return nextSaveUri;
  }

  @override
  Future<bool> shareFile({
    required String fileName,
    required Uint8List bytes,
  }) async {
    shareCalls++;
    savedFileName = fileName;
    savedBytes = Uint8List.fromList(bytes);
    return shareResult;
  }

  @override
  Future<Uint8List?> readSavedFile(Uri uri) async {
    if (usePlatformReadSavedFile) {
      return const PlatformDataBackupAdapter().readSavedFile(uri);
    }
    if (readBackError != null) throw readBackError!;
    if (forceNullReadBack) return null;
    return readBackOverride ?? savedBytes;
  }
}

Widget _app(Session s, _FakeBackupAdapter adapter) {
  return MaterialApp(
    theme: spendTheme(Brightness.light),
    home: DataPage(s, adapter: adapter),
  );
}

Future<void> _seedLive(Session s, {String bankName = 'Live Bank', int opening = 500000}) async {
  await s.write((db) => db.setup(bankName, 'bank', opening, 1));
}

Future<void> _pumpUntilSettled(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    final dialogOpen = find.byType(AlertDialog).evaluate().isNotEmpty;
    final busy = find.byType(LinearProgressIndicator).evaluate().isNotEmpty;
    if (i >= 4 && (dialogOpen || !busy)) {
      break;
    }
  }
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    120,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await _pumpUntilSettled(tester);
}

void main() {
  late Directory dir;
  late _MemoryKeyStore store;
  late _FakeAuthDriver auth;
  late BackupCrypto crypto;
  late _FakeBackupAdapter adapter;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ms_data_page_test_');
    store = _MemoryKeyStore();
    auth = _FakeAuthDriver();
    crypto = const BackupCrypto(
      params: Argon2idParams.testFast,
      useIsolate: false,
    );
    adapter = _FakeBackupAdapter();
  });

  tearDown(() {
    if (dir.existsSync()) {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  Vault makeVault([Directory? targetDir, _MemoryKeyStore? targetStore]) => Vault(
    directory: targetDir ?? dir,
    keyStore: targetStore ?? store,
    authDriver: auth,
    crypto: crypto,
  );

  testWidgets('DataPage separates Back up, Restore, and Reset ledger sections', (
    tester,
  ) async {
    final s = Session(vault: makeVault());
    await s.start();
    await _seedLive(s);

    await tester.pumpWidget(_app(s, adapter));
    await tester.pumpAndSettle();

    expect(find.text('Data & Backup'), findsOneWidget);
    expect(find.text('Back up'), findsOneWidget);
    expect(find.text('No backup yet'), findsOneWidget);
    expect(find.text('Save encrypted backup'), findsOneWidget);
    expect(find.text('Share encrypted backup'), findsOneWidget);
    expect(find.text('Restore'), findsOneWidget);
    expect(find.text('Choose backup'), findsOneWidget);

    final resetBtn = find.widgetWithText(OutlinedButton, 'Reset ledger');
    await tester.scrollUntilVisible(
      resetBtn,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(resetBtn, findsOneWidget);

    await s.db?.close();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('oversize unknown-length stream is rejected without altering live ledger', (
    tester,
  ) async {
    final s = Session(vault: makeVault());
    await s.start();
    await _seedLive(s, bankName: 'Original Bank', opening: 750000);

    // Report unknown length (null), then yield 65 MiB across chunks.
    final chunk = Uint8List(5 * 1024 * 1024);
    adapter.nextPick = PickedBackupFile(
      length: () async => null,
      openStream: () => Stream.fromIterable(List.filled(13, chunk)),
    );

    await tester.pumpWidget(_app(s, adapter));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Restore passphrase'),
      'correct-passphrase-123',
    );
    await _scrollAndTap(tester, find.text('Choose backup'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();

    expect(find.textContaining('exceeds 64 MiB'), findsOneWidget);
    expect(s.book!.accounts.single.name, 'Original Bank');
    expect(s.book!.owned, 750000);

    await s.db?.close();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('restore preview honors hide_amounts and pre-restore cancel aborts safely', (
    tester,
  ) async {
    final srcDir = Directory.systemTemp.createTempSync('ms_data_src_');
    try {
      final srcVault = makeVault(srcDir, _MemoryKeyStore());
      final srcDb = await srcVault.open();
      await srcDb.setup('Incoming Bank', 'bank', 990000, 1);
      final incomingBytes = await srcVault.export(srcDb, 'incoming-pass-123');
      await srcDb.close();

      final s = Session(vault: makeVault());
      await s.start();
      await _seedLive(s, bankName: 'Previous Bank', opening: 220000);
      await s.preference('hide_amounts', 'true');
      s.hidden = true;

      adapter.nextPick = PickedBackupFile(
        length: () async => incomingBytes.length,
        openStream: () => Stream.value(incomingBytes),
      );
      // User cancels pre-restore save picker.
      adapter.nextSaveUri = null;

      await tester.pumpWidget(_app(s, adapter));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Restore passphrase'),
        'incoming-pass-123',
      );
      await _scrollAndTap(tester, find.text('Choose backup'));

      // Preview dialog masks amount when hidden.
      expect(find.text('Replace this ledger?'), findsOneWidget);
      expect(find.textContaining('Owned balance ••••'), findsOneWidget);
      expect(find.textContaining('9,900'), findsNothing);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Enter pre-restore passphrase.
      await tester.enterText(
        find.widgetWithText(TextField, 'Pre-restore passphrase'),
        'backup-live-pass-123',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Confirm pre-restore passphrase'),
        'backup-live-pass-123',
      );
      await tester.tap(find.text('Save & verify backup'));
      await _pumpUntilSettled(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
      await tester.pumpAndSettle();

      expect(adapter.saveCalls, 1);
      expect(
        find.text('Pre-restore backup cancelled. Your current ledger was not replaced.'),
        findsOneWidget,
      );
      expect(s.book!.accounts.single.name, 'Previous Bank');
      expect(s.book!.owned, 220000);

      await s.db?.close();
      await tester.pumpWidget(const SizedBox());
    } finally {
      srcDir.deleteSync(recursive: true);
    }
  });

  testWidgets('restore over live ledger saves recoverable pre-restore MSB backup and replaces', (
    tester,
  ) async {
    final srcDir = Directory.systemTemp.createTempSync('ms_data_src2_');
    try {
      final srcVault = makeVault(srcDir, _MemoryKeyStore());
      final srcDb = await srcVault.open();
      await srcDb.setup('Restored Bank', 'bank', 880000, 1);
      final incomingBytes = await srcVault.export(srcDb, 'incoming-pass-123');
      await srcDb.close();

      final s = Session(vault: makeVault());
      await s.start();
      await _seedLive(s, bankName: 'Previous Bank', opening: 310000);

      adapter.nextPick = PickedBackupFile(
        length: () async => incomingBytes.length,
        openStream: () => Stream.value(incomingBytes),
      );
      adapter.nextSaveUri = Uri.file('${dir.path}/pre-restore.msb');

      await tester.pumpWidget(_app(s, adapter));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Restore passphrase'),
        'incoming-pass-123',
      );
      await _scrollAndTap(tester, find.text('Choose backup'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Pre-restore passphrase'),
        'prev-ledger-pass-123',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Confirm pre-restore passphrase'),
        'prev-ledger-pass-123',
      );
      await tester.tap(find.text('Save & verify backup'));
      await _pumpUntilSettled(tester);

      // Live ledger is now replaced.
      expect(s.book!.accounts.single.name, 'Restored Bank');
      expect(s.book!.owned, 880000);
      expect(adapter.savedBytes, isNotNull);
      expect(adapter.savedFileName, startsWith('mindful-pre-restore-'));

      // Verify the saved pre-restore file independently recovers Previous Bank!
      final recoveredPrev = await s.vault.verifyBackup(
        adapter.savedBytes!,
        'prev-ledger-pass-123',
      );
      expect(recoveredPrev.accounts.single.name, 'Previous Bank');
      expect(recoveredPrev.owned, 310000);

      // Verify no passphrase leaked into preferences.
      for (final val in s.book!.prefs.values) {
        expect(val, isNot(contains('prev-ledger-pass-123')));
        expect(val, isNot(contains('incoming-pass-123')));
      }

      await s.db?.close();
      await tester.pumpWidget(const SizedBox());
    } finally {
      srcDir.deleteSync(recursive: true);
    }
  });

  testWidgets('pre-restore output verification mismatch aborts safely', (
    tester,
  ) async {
    final srcDir = Directory.systemTemp.createTempSync('ms_data_src3_');
    try {
      final srcVault = makeVault(srcDir, _MemoryKeyStore());
      final srcDb = await srcVault.open();
      await srcDb.setup('Incoming Bank', 'bank', 400000, 1);
      final incomingBytes = await srcVault.export(srcDb, 'incoming-pass-123');
      await srcDb.close();

      final s = Session(vault: makeVault());
      await s.start();
      await _seedLive(s, bankName: 'Safe Bank', opening: 123000);

      adapter.nextPick = PickedBackupFile(
        length: () async => incomingBytes.length,
        openStream: () => Stream.value(incomingBytes),
      );
      adapter.nextSaveUri = Uri.file('${dir.path}/pre-restore.msb');
      adapter.readBackOverride = Uint8List.fromList([0, 1, 2, 3]);

      await tester.pumpWidget(_app(s, adapter));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Restore passphrase'),
        'incoming-pass-123',
      );
      await _scrollAndTap(tester, find.text('Choose backup'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Pre-restore passphrase'),
        'safe-passphrase-123',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Confirm pre-restore passphrase'),
        'safe-passphrase-123',
      );
      await tester.tap(find.text('Save & verify backup'));
      await _pumpUntilSettled(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Pre-restore backup verification failed. Your current ledger was not replaced.',
        ),
        findsOneWidget,
      );
      expect(s.book!.accounts.single.name, 'Safe Bank');
      expect(s.book!.owned, 123000);

      await s.db?.close();
      await tester.pumpWidget(const SizedBox());
    } finally {
      srcDir.deleteSync(recursive: true);
    }
  });

  testWidgets('empty-ledger first run skips pre-restore export and restores directly', (
    tester,
  ) async {
    final srcDir = Directory.systemTemp.createTempSync('ms_data_src4_');
    try {
      final srcVault = makeVault(srcDir, _MemoryKeyStore());
      final srcDb = await srcVault.open();
      await srcDb.setup('Fresh Bank', 'bank', 555000, 1);
      final incomingBytes = await srcVault.export(srcDb, 'incoming-pass-123');
      await srcDb.close();

      final s = Session(vault: makeVault());
      await s.start();
      expect(s.book!.accounts, isEmpty);

      adapter.nextPick = PickedBackupFile(
        length: () async => incomingBytes.length,
        openStream: () => Stream.value(incomingBytes),
      );

      await tester.pumpWidget(_app(s, adapter));
      await tester.pumpAndSettle();

      expect(find.text('Save encrypted backup'), findsNothing);
      await tester.enterText(
        find.widgetWithText(TextField, 'Restore passphrase'),
        'incoming-pass-123',
      );
      await _scrollAndTap(tester, find.text('Choose backup'));
      await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
      await _pumpUntilSettled(tester);

      expect(adapter.saveCalls, 0);
      expect(s.book!.accounts.single.name, 'Fresh Bank');
      expect(s.book!.owned, 555000);

      await s.db?.close();
      await tester.pumpWidget(const SizedBox());
    } finally {
      srcDir.deleteSync(recursive: true);
    }
  });

  testWidgets('Reset ledger requires confirmations and device auth when lock is enabled', (
    tester,
  ) async {
    final s = Session(vault: makeVault());
    await s.start();
    await _seedLive(s);
    await s.preference('lock', 'true');
    auth.result = false;

    await tester.pumpWidget(_app(s, adapter));
    await tester.pumpAndSettle();

    await _scrollAndTap(tester, find.widgetWithText(OutlinedButton, 'Reset ledger'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(auth.calls, 1);
    expect(s.book!.accounts, hasLength(1));

    await s.db?.close();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('pre-restore null read-back fails verification and aborts swap', (
    tester,
  ) async {
    await _expectPreRestoreFailureAbortsSwap(
      tester,
      dir: dir,
      makeVault: makeVault,
      adapter: adapter,
      configureFailure: () {
        adapter.forceNullReadBack = true;
      },
    );
  });

  testWidgets(
    'pre-restore PlatformException read-back fails verification and aborts swap',
    (tester) async {
      await _expectPreRestoreFailureAbortsSwap(
        tester,
        dir: dir,
        makeVault: makeVault,
        adapter: adapter,
        configureFailure: () {
          adapter.readBackError = PlatformException(
            code: 'io_error',
            message: 'Failed to read document.',
          );
        },
      );
    },
  );

  testWidgets(
    'pre-restore content:// mismatched bytes via MethodChannel abort swap',
    (tester) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      messenger.setMockMethodCallHandler(
        PlatformDataBackupAdapter.backupIoChannel,
        (call) async {
          expect(call.method, 'readDocument');
          return Uint8List.fromList([0, 1, 2, 3]);
        },
      );
      try {
        await _expectPreRestoreFailureAbortsSwap(
          tester,
          dir: dir,
          makeVault: makeVault,
          adapter: adapter,
          configureFailure: () {
            adapter.usePlatformReadSavedFile = true;
          },
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
        messenger.setMockMethodCallHandler(
          PlatformDataBackupAdapter.backupIoChannel,
          null,
        );
      }
    },
  );

  test(
    'PlatformDataBackupAdapter.readSavedFile reads content:// via MethodChannel on Android',
    () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const adapter = PlatformDataBackupAdapter();
      const channel = PlatformDataBackupAdapter.backupIoChannel;
      final contentUri = Uri.parse(
        'content://com.android.externalstorage.documents/document/backup.msb',
      );
      final expectedBytes = Uint8List.fromList([10, 20, 30, 40]);

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        messenger.setMockMethodCallHandler(channel, null);
      });

      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'readDocument');
        expect(call.arguments, {
          'uri': contentUri.toString(),
          'maxBytes': maxBackupImportBytes,
        });
        return expectedBytes;
      });

      final readBack = await adapter.readSavedFile(contentUri);
      expect(readBack, expectedBytes);

      messenger.setMockMethodCallHandler(channel, (_) async => null);
      expect(await adapter.readSavedFile(contentUri), isNull);

      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: 'file_too_large'),
      );
      expect(
        () => adapter.readSavedFile(contentUri),
        throwsA(isA<PlatformException>()),
      );
    },
  );

  test(
    'PlatformDataBackupAdapter.readSavedFile reads file:// locally without invoking MethodChannel',
    () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const adapter = PlatformDataBackupAdapter();
      const channel = PlatformDataBackupAdapter.backupIoChannel;
      var channelCalled = false;
      final localFile = File('${dir.path}/local-backup.msb');
      final expectedBytes = Uint8List.fromList([1, 2, 3, 4, 5]);
      localFile.writeAsBytesSync(expectedBytes);

      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      messenger.setMockMethodCallHandler(channel, (_) async {
        channelCalled = true;
        return null;
      });

      final readBack = await adapter.readSavedFile(localFile.uri);
      expect(readBack, expectedBytes);
      expect(channelCalled, isFalse);
    },
  );
}

Future<void> _expectPreRestoreFailureAbortsSwap(
  WidgetTester tester, {
  required Directory dir,
  required Vault Function([Directory?, _MemoryKeyStore?]) makeVault,
  required _FakeBackupAdapter adapter,
  required VoidCallback configureFailure,
}) async {
  final srcDir = Directory.systemTemp.createTempSync('ms_data_src_fail_');
  try {
    final srcVault = makeVault(srcDir, _MemoryKeyStore());
    final srcDb = await srcVault.open();
    await srcDb.setup('Incoming Bank', 'bank', 400000, 1);
    final incomingBytes = await srcVault.export(srcDb, 'incoming-pass-123');
    await srcDb.close();

    final s = Session(vault: makeVault(dir));
    await s.start();
    await _seedLive(s, bankName: 'Safe Bank', opening: 123000);

    adapter.nextPick = PickedBackupFile(
      length: () async => incomingBytes.length,
      openStream: () => Stream.value(incomingBytes),
    );
    adapter.nextSaveUri = Uri.parse(
      'content://com.android.externalstorage.documents/document/pre-restore.msb',
    );
    configureFailure();

    await tester.pumpWidget(_app(s, adapter));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Restore passphrase'),
      'incoming-pass-123',
    );
    await _scrollAndTap(tester, find.text('Choose backup'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Pre-restore passphrase'),
      'safe-passphrase-123',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Confirm pre-restore passphrase'),
      'safe-passphrase-123',
    );
    await tester.tap(find.text('Save & verify backup'));
    await _pumpUntilSettled(tester);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Pre-restore backup verification failed. Your current ledger was not replaced.',
      ),
      findsOneWidget,
    );
    expect(s.book!.accounts.single.name, 'Safe Bank');
    expect(s.book!.owned, 123000);

    await s.db?.close();
    await tester.pumpWidget(const SizedBox());
  } finally {
    srcDir.deleteSync(recursive: true);
  }
}
