import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/data/backup/backup_snapshot.dart';
import 'package:mindful_spend/data/db/ledger_db.dart';
import 'package:mindful_spend/domain/ledger.dart';
import 'package:mindful_spend/platform/vault.dart';
import 'package:sqlite3/sqlite3.dart';

class _MemoryKeyStore implements VaultKeyStore {
  String? live;
  String? staging;

  @override
  Future<String?> readLiveKey() async => live;

  @override
  Future<void> writeLiveKey(String hexKey) async {
    live = hexKey;
  }

  @override
  Future<void> deleteLiveKey() async {
    live = null;
  }

  @override
  Future<String?> readStagingKey() async => staging;

  @override
  Future<void> writeStagingKey(String hexKey) async {
    staging = hexKey;
  }

  @override
  Future<void> deleteStagingKey() async {
    staging = null;
  }
}

class _FakeAuthDriver implements VaultAuthDriver {
  bool result = true;
  String? lastReason;
  int calls = 0;

  @override
  Future<bool> authenticate({required String reason}) async {
    calls++;
    lastReason = reason;
    return result;
  }
}

const List<int> _sqliteMagic = <int>[
  0x53, 0x51, 0x4C, 0x69, 0x74, 0x65, 0x20, 0x66, // "SQLite f"
  0x6F, 0x72, 0x6D, 0x61, 0x74, 0x20, 0x33, 0x00, // "ormat 3\0"
];

bool _startsWithSqliteHeader(File file) {
  final bytes = file.readAsBytesSync();
  if (bytes.length < _sqliteMagic.length) return false;
  for (var i = 0; i < _sqliteMagic.length; i++) {
    if (bytes[i] != _sqliteMagic[i]) return false;
  }
  return true;
}

bool _containsAscii(Uint8List haystack, String needle) {
  final target = utf8.encode(needle);
  if (target.isEmpty || haystack.length < target.length) return false;
  for (var i = 0; i <= haystack.length - target.length; i++) {
    var match = true;
    for (var j = 0; j < target.length; j++) {
      if (haystack[i + j] != target[j]) {
        match = false;
        break;
      }
    }
    if (match) return true;
  }
  return false;
}

Future<void> _seedSyntheticLedger(LedgerDb db) async {
  await db.setup('Synth Bank', 'bank', 1000000, 31);
  await db.account(null, 'Synth Cash', 'cash', opening: 50000);
  var ledger = await db.load();
  final bank = ledger.accounts.firstWhere((a) => a.name == 'Synth Bank');
  final cash = ledger.accounts.firstWhere((a) => a.name == 'Synth Cash');
  final groc = ledger.categories.firstWhere((c) => c.name == 'Groceries');
  final house = ledger.categories.firstWhere((c) => c.name == 'Household');
  final care = ledger.categories.firstWhere((c) => c.name == 'Personal Care');
  final salary = ledger.categories.firstWhere((c) => c.name == 'Salary');

  await db.budget(DateTime(2024, 5, 31), 800000, {groc.id: 300000});
  await db.save(
    Entry(
      id: 'synth-purchase-1',
      kind: 'purchase',
      date: DateTime(2024, 5, 10),
      accountId: bank.id,
      amount: 245000,
      lines: [
        Line(groc.id, 160000, 'Synthetic vegetables'),
        Line(house.id, 65000),
        Line(care.id, 20000),
      ],
      merchant: 'SYNTH_MERCHANT_SECRET',
      note: 'SYNTH_NOTE_SECRET',
      method: 'UPI',
    ),
  );
  await db.save(
    Entry(
      id: 'synth-income-1',
      kind: 'income',
      date: DateTime(2024, 5, 2),
      accountId: bank.id,
      amount: 500000,
      lines: [Line(salary.id, 500000)],
      merchant: 'Synthetic Employer',
    ),
  );
  await db.save(
    Entry(
      id: 'synth-transfer-1',
      kind: 'transfer',
      date: DateTime(2024, 5, 11),
      accountId: bank.id,
      toId: cash.id,
      amount: 50000,
    ),
  );
  await db.save(
    Entry(
      id: 'synth-voided-1',
      kind: 'purchase',
      date: DateTime(2024, 5, 12),
      accountId: cash.id,
      amount: 1000,
      lines: [Line(groc.id, 1000)],
      merchant: 'Voided Coffee',
    ),
  );
  await db.voidEvent('synth-voided-1', true);
  await db.preferences({'theme_mode': 'dark', 'hide_amounts': 'false'});
}

Future<Map<String, Object?>> _logicalDigest(LedgerDb db) async {
  final snapshot = await exportLedgerSnapshot(db);
  return snapshot['tables']! as Map<String, Object?>;
}

void main() {
  final pass = generateHexKey();
  late Directory tempDir;
  late _MemoryKeyStore keyStore;
  late _FakeAuthDriver authDriver;
  late BackupCrypto fastCrypto;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('ms_vault_test_');
    keyStore = _MemoryKeyStore();
    authDriver = _FakeAuthDriver();
    fastCrypto = const BackupCrypto(
      params: Argon2idParams.testFast,
      useIsolate: false,
    );
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  Vault makeVault([Directory? dir, _MemoryKeyStore? store]) => Vault(
    directory: dir ?? tempDir,
    keyStore: store ?? keyStore,
    authDriver: authDriver,
    crypto: fastCrypto,
  );

  group('Encrypted SQLite (G-03 / TST-001)', () {
    test(
      'raw DB header is encrypted, keyless open fails, keyed reopen matches',
      () async {
        final vault = makeVault();
        var db = await vault.open();
        await _seedSyntheticLedger(db);
        final before = await _logicalDigest(db);
        await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE);');
        await db.close();

        final dbFile = File(
          '${tempDir.path}${Platform.pathSeparator}mindful_spend.sqlite',
        );
        expect(dbFile.existsSync(), isTrue);
        expect(dbFile.lengthSync(), greaterThan(4096));

        // (a) Header proof: first 16 bytes != "SQLite format 3\0".
        expect(_startsWithSqliteHeader(dbFile), isFalse);

        // (b) Raw file contains no plaintext synthetic merchant/note strings.
        final rawBytes = dbFile.readAsBytesSync();
        expect(_containsAscii(rawBytes, 'SYNTH_MERCHANT_SECRET'), isFalse);
        expect(_containsAscii(rawBytes, 'SYNTH_NOTE_SECRET'), isFalse);

        // (c) Keyless open fails immediately on read.
        final keyless = sqlite3.open(dbFile.path);
        try {
          expect(
            () => keyless.select('SELECT count(*) FROM sqlite_master;'),
            throwsA(isA<SqliteException>()),
          );
        } finally {
          keyless.close();
        }

        // (d) Wrong-key open fails cleanly and never wipes the existing file.
        final wrongStore = _MemoryKeyStore()..live = generateHexKey();
        final wrongVault = makeVault(tempDir, wrongStore);
        await expectLater(
          () => wrongVault.open(),
          throwsA(
            isA<VaultException>().having(
              (e) => e.code,
              'code',
              VaultErrorCode.databaseOpenFailed,
            ),
          ),
        );
        expect(dbFile.existsSync(), isTrue);

        // (e) Keyed reopen reads exact synthetic fixture back.
        db = await vault.open();
        expect(await _logicalDigest(db), equals(before));
        await db.close();
      },
    );

    test(
      'open() refuses silent empty fallback when live DEK is missing',
      () async {
        final vault = makeVault();
        final db = await vault.open();
        await _seedSyntheticLedger(db);
        await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE);');
        await db.close();

        final originalKey = keyStore.live!;
        await keyStore.deleteLiveKey();

        await expectLater(
          () => vault.open(),
          throwsA(
            isA<VaultException>().having(
              (e) => e.code,
              'code',
              VaultErrorCode.missingKey,
            ),
          ),
        );
        // KeyStore untouched and live file still present.
        expect(keyStore.live, isNull);
        expect(
          File(
            '${tempDir.path}${Platform.pathSeparator}mindful_spend.sqlite',
          ).existsSync(),
          isTrue,
        );

        // Restoring key reopens cleanly.
        await keyStore.writeLiveKey(originalKey);
        final reopened = await vault.open();
        final loaded = await reopened.load();
        expect(loaded.owned, 1305000);
        await reopened.close();
      },
    );

    test(
      'authenticate() delegates with PIN fallback and returns false safely',
      () async {
        final vault = makeVault();
        authDriver.result = true;
        expect(await vault.authenticate(), isTrue);
        expect(authDriver.calls, 1);
        expect(authDriver.lastReason, isNotEmpty);

        authDriver.result = false;
        expect(await vault.authenticate(), isFalse);
        expect(authDriver.calls, 2);
      },
    );
  });

  group('Versioned AEAD + Argon2id backup codec', () {
    test('round-trips via isolate with zero plaintext leakage', () async {
      final vault = Vault(
        directory: tempDir,
        keyStore: keyStore,
        authDriver: authDriver,
        crypto: const BackupCrypto(
          params: Argon2idParams.testFast,
          useIsolate: true,
        ),
      );
      final db = await vault.open();
      await _seedSyntheticLedger(db);
      final expected = await _logicalDigest(db);

      final backup = await vault.export(db, pass);
      // Header magic matches v1.
      expect(utf8.decode(backup.sublist(0, 8)), 'MSBKUP01');
      expect(backup[8], 1);
      // No plaintext synthetic strings or passphrase in backup bytes.
      expect(_containsAscii(backup, 'SYNTH_MERCHANT_SECRET'), isFalse);
      expect(_containsAscii(backup, 'SYNTH_NOTE_SECRET'), isFalse);
      expect(_containsAscii(backup, pass), isFalse);

      final preview = await vault.preview(backup, pass);
      expect(preview.owned, 1305000);
      // 2 opening + 1 purchase + 1 income + 1 transfer = 5 posted (voided excluded from load()).
      expect(preview.entries.length, 5);

      final stagingFile = File(
        '${tempDir.path}${Platform.pathSeparator}mindful_spend.staging.sqlite',
      );
      expect(stagingFile.existsSync(), isTrue);
      expect(_startsWithSqliteHeader(stagingFile), isFalse);
      expect(
        _containsAscii(stagingFile.readAsBytesSync(), 'SYNTH_MERCHANT_SECRET'),
        isFalse,
      );

      final replaced = await vault.replace(db);
      expect(await _logicalDigest(replaced), equals(expected));
      await replaced.close();
    });

    test(
      'rejects empty passphrase, wrong passphrase, truncation, and tampering',
      () async {
        final vault = makeVault();
        final db = await vault.open();
        await _seedSyntheticLedger(db);
        final before = await _logicalDigest(db);

        await expectLater(
          () => vault.export(db, ''),
          throwsA(
            isA<BackupException>().having(
              (e) => e.code,
              'code',
              BackupErrorCode.invalidPassphrase,
            ),
          ),
        );

        final backup = await vault.export(db, pass);

        // Wrong passphrase.
        await expectLater(
          () => vault.preview(backup, generateHexKey()),
          throwsA(
            isA<BackupException>().having(
              (e) => e.code,
              'code',
              BackupErrorCode.authenticationFailed,
            ),
          ),
        );

        // Truncated file.
        final truncated = backup.sublist(0, backup.length - 10);
        await expectLater(
          () => vault.preview(truncated, pass),
          throwsA(isA<BackupException>()),
        );

        // Header AAD tampering (flip salt byte).
        final tamperedSalt = Uint8List.fromList(backup);
        tamperedSalt[30] ^= 0x01;
        await expectLater(
          () => vault.preview(tamperedSalt, pass),
          throwsA(
            isA<BackupException>().having(
              (e) => e.code,
              'code',
              BackupErrorCode.authenticationFailed,
            ),
          ),
        );

        // Ciphertext tampering.
        final tamperedBody = Uint8List.fromList(backup);
        tamperedBody[tamperedBody.length - 20] ^= 0x80;
        await expectLater(
          () => vault.preview(tamperedBody, pass),
          throwsA(
            isA<BackupException>().having(
              (e) => e.code,
              'code',
              BackupErrorCode.authenticationFailed,
            ),
          ),
        );

        // Unsupported version.
        final wrongVersion = Uint8List.fromList(backup);
        wrongVersion[8] = 99;
        await expectLater(
          () => vault.preview(wrongVersion, pass),
          throwsA(
            isA<BackupException>().having(
              (e) => e.code,
              'code',
              BackupErrorCode.unsupportedVersion,
            ),
          ),
        );

        // Invalid KDF parameters (memory below minimum).
        final badParams = Uint8List.fromList(backup);
        ByteData.sublistView(badParams).setUint32(12, 1, Endian.big);
        await expectLater(
          () => vault.preview(badParams, pass),
          throwsA(
            isA<BackupException>().having(
              (e) => e.code,
              'code',
              BackupErrorCode.invalidParameters,
            ),
          ),
        );

        // Live DB completely untouched and no staging/marker left behind.
        expect(await _logicalDigest(db), equals(before));
        expect(
          File(
            '${tempDir.path}${Platform.pathSeparator}mindful_spend.staging.sqlite',
          ).existsSync(),
          isFalse,
        );
        expect(
          File(
            '${tempDir.path}${Platform.pathSeparator}restore_state.json',
          ).existsSync(),
          isFalse,
        );
        await db.close();
      },
    );

    test(
      'rejects decrypted payload with unbalanced split or floating-point money',
      () async {
        final vault = makeVault();
        final db = await vault.open();
        await _seedSyntheticLedger(db);
        final snapshot = await exportLedgerSnapshot(db);

        // Tamper allocation by -1 paisa.
        final tables = snapshot['tables']! as Map<String, Object?>;
        final allocations =
            (tables['allocations']! as List<Map<String, Object?>>);
        allocations.first['amount_minor'] =
            (allocations.first['amount_minor']! as int) - 1;
        final badSplitBytes = await fastCrypto.encryptEnvelope(snapshot, pass);

        await expectLater(
          () => vault.preview(badSplitBytes, pass),
          throwsA(
            isA<BackupException>().having(
              (e) => e.code,
              'code',
              BackupErrorCode.invalidPayload,
            ),
          ),
        );

        // Reject float money column.
        allocations.first['amount_minor'] = 160000.5;
        final floatBytes = await fastCrypto.encryptEnvelope(snapshot, pass);
        await expectLater(
          () => vault.preview(floatBytes, pass),
          throwsA(
            isA<BackupException>().having(
              (e) => e.code,
              'code',
              BackupErrorCode.invalidPayload,
            ),
          ),
        );

        // Staging cleaned up automatically on validation failure.
        expect(
          File(
            '${tempDir.path}${Platform.pathSeparator}mindful_spend.staging.sqlite',
          ).existsSync(),
          isFalse,
        );
        expect(
          File(
            '${tempDir.path}${Platform.pathSeparator}restore_state.json',
          ).existsSync(),
          isFalse,
        );
        await db.close();
      },
    );
  });

  group('Missing-DEK restore, cancel, and T09 crash recovery', () {
    test(
      'preview & replace work with missing live DEK (fresh reinstall & existing DB)',
      () async {
        // Export from source vault.
        final sourceDir = Directory.systemTemp.createTempSync('ms_vault_src_');
        try {
          final sourceVault = makeVault(sourceDir, _MemoryKeyStore());
          final srcDb = await sourceVault.open();
          await _seedSyntheticLedger(srcDb);
          final expected = await _logicalDigest(srcDb);
          final backupBytes = await sourceVault.export(srcDb, pass);
          await srcDb.close();

          // Scenario A: Fresh reinstall (no live.sqlite, no DEK).
          final reinstallDir = Directory.systemTemp.createTempSync(
            'ms_vault_reinstall_',
          );
          try {
            final reinstallStore = _MemoryKeyStore();
            final reinstallVault = makeVault(reinstallDir, reinstallStore);
            final preview = await reinstallVault.preview(backupBytes, pass);
            expect(preview.owned, 1305000);
            expect(reinstallStore.live, isNull);
            expect(reinstallStore.staging, isNotNull);

            final restored = await reinstallVault.replace(null);
            expect(reinstallStore.live, isNotNull);
            expect(reinstallStore.staging, isNull);
            expect(await _logicalDigest(restored), equals(expected));
            await restored.close();

            // Reopen after clean boot works with promoted DEK.
            final reopened = await reinstallVault.open();
            expect(await _logicalDigest(reopened), equals(expected));
            await reopened.close();
          } finally {
            reinstallDir.deleteSync(recursive: true);
          }

          // Scenario B: Existing live.sqlite whose DEK was lost; cancel leaves live untouched.
          final lostKeyStore = _MemoryKeyStore();
          final lostKeyVault = makeVault(sourceDir, lostKeyStore);
          await lostKeyVault.preview(backupBytes, pass);
          expect(lostKeyStore.staging, isNotNull);
          expect(lostKeyStore.live, isNull);
          await lostKeyVault.cancel();
          expect(lostKeyStore.staging, isNull);
          expect(
            File(
              '${sourceDir.path}${Platform.pathSeparator}mindful_spend.staging.sqlite',
            ).existsSync(),
            isFalse,
          );

          // Now confirm replace with missing live DEK.
          await lostKeyVault.preview(backupBytes, pass);
          final recovered = await lostKeyVault.replace(null);
          expect(lostKeyStore.live, isNotNull);
          expect(lostKeyStore.staging, isNull);
          expect(await _logicalDigest(recovered), equals(expected));
          await recovered.close();
        } finally {
          sourceDir.deleteSync(recursive: true);
        }
      },
    );

    test(
      'retains .rollback.sqlite until next clean open and restores cleanly',
      () async {
        final vault = makeVault();
        var db = await vault.open();
        await _seedSyntheticLedger(db);
        final backupA = await vault.export(db, pass);
        final digestA = await _logicalDigest(db);

        // Mutate live DB to state B.
        final ledger = await db.load();
        final bank = ledger.accounts.firstWhere((a) => a.name == 'Synth Bank');
        final groc = ledger.categories.firstWhere((c) => c.name == 'Groceries');
        await db.save(
          Entry(
            id: 'mutation-b',
            kind: 'purchase',
            date: DateTime(2024, 5, 20),
            accountId: bank.id,
            amount: 12345,
            lines: [Line(groc.id, 12345)],
          ),
        );
        expect(await _logicalDigest(db), isNot(equals(digestA)));

        await vault.preview(backupA, pass);
        db = await vault.replace(db);
        expect(await _logicalDigest(db), equals(digestA));

        final manager = RestoreManager(tempDir);
        expect(manager.readPhase(), RestorePhase.committed);
        expect(manager.rollbackFile.existsSync(), isTrue);
        await db.close();

        // Next clean open verifies live and removes rollback + marker.
        db = await vault.open();
        expect(await _logicalDigest(db), equals(digestA));
        expect(manager.rollbackFile.existsSync(), isFalse);
        expect(manager.markerFile.existsSync(), isFalse);
        await db.close();
      },
    );

    test(
      'T09 boot recovery handles validating, all 4 swapping states, and verifying',
      () async {
        final manager = RestoreManager(tempDir);

        // Create valid live DB (digest A).
        final vault = makeVault();
        var db = await vault.open();
        await _seedSyntheticLedger(db);
        final digestA = await _logicalDigest(db);
        await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE);');
        await db.close();
        final liveBytes = manager.liveFile.readAsBytesSync();
        db = await vault.open();
        await db.account(
          null,
          'Second synthetic account',
          'cash',
          opening: 100,
        );
        final digestB = await _logicalDigest(db);
        expect(digestB, isNot(equals(digestA)));
        final backupB = await vault.export(db, pass);
        await db.close();
        manager.liveFile.writeAsBytesSync(liveBytes, flush: true);
        // Helper to prepare valid staging file containing digest B.
        Future<Uint8List> makeStagingBytes() async {
          await vault.preview(backupB, pass);
          final bytes = manager.stagingFile.readAsBytesSync();
          await vault.cancel();
          return bytes;
        }

        final stagingBytes = await makeStagingBytes();

        // Case 0: killed during validating -> keep live, delete staging & marker.
        manager.stagingFile.writeAsBytesSync(stagingBytes, flush: true);
        manager.writePhase(RestorePhase.validating);
        db = await vault.open();
        expect(await _logicalDigest(db), equals(digestA));
        expect(manager.stagingFile.existsSync(), isFalse);
        expect(manager.markerFile.existsSync(), isFalse);
        await db.close();

        // Swapping state 1: live + staging present, rollback absent -> keep live, delete staging.
        manager.stagingFile.writeAsBytesSync(stagingBytes, flush: true);
        manager.writePhase(RestorePhase.swapping);
        db = await vault.open();
        expect(await _logicalDigest(db), equals(digestA));
        expect(manager.stagingFile.existsSync(), isFalse);
        expect(manager.markerFile.existsSync(), isFalse);
        await db.close();

        // Swapping state 2: live absent, staging + rollback present -> restore rollback, delete staging.
        manager.liveFile.renameSync(manager.rollbackPath);
        manager.stagingFile.writeAsBytesSync(stagingBytes, flush: true);
        manager.writePhase(RestorePhase.swapping);
        db = await vault.open();
        expect(await _logicalDigest(db), equals(digestA));
        expect(manager.stagingFile.existsSync(), isFalse);
        expect(manager.rollbackFile.existsSync(), isFalse);
        expect(manager.markerFile.existsSync(), isFalse);
        await db.close();

        // Swapping state 3a: live (valid) + rollback present, staging absent -> advance to committed, keep rollback.
        manager.liveFile.writeAsBytesSync(stagingBytes, flush: true);
        manager.rollbackFile.writeAsBytesSync(liveBytes, flush: true);
        manager.writePhase(RestorePhase.swapping);
        db = await vault.open();
        expect(await _logicalDigest(db), equals(digestB));
        expect(manager.readPhase(), RestorePhase.committed);
        expect(manager.rollbackFile.existsSync(), isTrue);
        await db.close();

        // Next clean boot cleans up committed rollback.
        db = await vault.open();
        expect(manager.rollbackFile.existsSync(), isFalse);
        expect(manager.markerFile.existsSync(), isFalse);
        await db.close();

        // Swapping state 3b: live (corrupt) + rollback present, staging absent -> restore rollback.
        manager.rollbackFile.writeAsBytesSync(liveBytes, flush: true);
        manager.liveFile.writeAsBytesSync(
          Uint8List.fromList([1, 2, 3, 4]),
          flush: true,
        );
        manager.writePhase(RestorePhase.swapping);
        db = await vault.open();
        expect(await _logicalDigest(db), equals(digestA));
        expect(manager.rollbackFile.existsSync(), isFalse);
        expect(manager.markerFile.existsSync(), isFalse);
        await db.close();

        // Swapping state 4: live & staging absent, rollback present -> restore rollback.
        manager.liveFile.renameSync(manager.rollbackPath);
        manager.writePhase(RestorePhase.swapping);
        db = await vault.open();
        expect(await _logicalDigest(db), equals(digestA));
        expect(manager.rollbackFile.existsSync(), isFalse);
        expect(manager.markerFile.existsSync(), isFalse);
        await db.close();

        // Verifying with corrupt live -> restore rollback.
        manager.rollbackFile.writeAsBytesSync(liveBytes, flush: true);
        manager.liveFile.writeAsBytesSync(
          Uint8List.fromList([9, 8, 7, 6]),
          flush: true,
        );
        manager.writePhase(RestorePhase.verifying);
        db = await vault.open();
        expect(await _logicalDigest(db), equals(digestA));
        expect(manager.rollbackFile.existsSync(), isFalse);
        expect(manager.markerFile.existsSync(), isFalse);
        await db.close();
      },
    );

    for (final crashPhase in [RestorePhase.swapping, RestorePhase.verifying]) {
      test(
        'replace() recovers stagingKey promotion during $crashPhase',
        () async {
          final vault = makeVault();
          var db = await vault.open();
          await _seedSyntheticLedger(db);
          final expected = await _logicalDigest(db);
          final backupBytes = await vault.export(db, pass);
          await db.close();

          // Simulate fresh reinstall that crashed between staging->live rename and liveKey write.
          final crashDir = Directory.systemTemp.createTempSync(
            'ms_vault_keycrash_',
          );
          try {
            final crashStore = _MemoryKeyStore();
            final crashVault = makeVault(crashDir, crashStore);
            await crashVault.preview(backupBytes, pass);

            final manager = RestoreManager(crashDir);
            manager.stagingFile.renameSync(manager.livePath);
            manager.writePhase(crashPhase);
            expect(crashStore.live, isNull);
            expect(crashStore.staging, isNotNull);

            // Next open promotes stagingKey -> liveKey and recovers cleanly.
            final recovered = await crashVault.open();
            expect(crashStore.live, isNotNull);
            expect(crashStore.staging, isNull);
            expect(await _logicalDigest(recovered), equals(expected));
            await recovered.close();
          } finally {
            crashDir.deleteSync(recursive: true);
          }
        },
      );
    }
  });

  group('S12 stream ceiling, verifyBackup, and full round-trip', () {
    test('readBoundedBytes enforces ceiling on unknown-length streams', () async {
      final exact = await readBoundedBytes(
        Stream.fromIterable([
          Uint8List.fromList([1, 2, 3]),
          Uint8List.fromList([4, 5]),
        ]),
        maxBytes: 5,
      );
      expect(exact, equals(Uint8List.fromList([1, 2, 3, 4, 5])));

      var yielded = 0;
      Stream<List<int>> oversized() async* {
        yielded++;
        yield Uint8List(4);
        yielded++;
        yield Uint8List(4);
        yielded++;
        yield Uint8List(1024);
      }

      await expectLater(
        () => readBoundedBytes(oversized(), maxBytes: 5),
        throwsA(
          isA<BackupException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.invalidFormat,
          ),
        ),
      );
      // Aborted as soon as byte 8 crossed the 5-byte ceiling without reading chunk 3.
      expect(yielded, 2);
    });

    test(
      'verifyBackup validates archive without mutating staging or live state',
      () async {
        final vault = makeVault();
        final db = await vault.open();
        await _seedSyntheticLedger(db);
        final backupBytes = await vault.export(db, pass);
        final beforeKey = keyStore.live;

        final verified = await vault.verifyBackup(backupBytes, pass);
        expect(verified.owned, 1305000);
        expect(keyStore.live, beforeKey);
        expect(keyStore.staging, isNull);
        expect(
          File(
            '${tempDir.path}${Platform.pathSeparator}mindful_spend.staging.sqlite',
          ).existsSync(),
          isFalse,
        );
        expect(
          File(
            '${tempDir.path}${Platform.pathSeparator}restore_state.json',
          ).existsSync(),
          isFalse,
        );

        await expectLater(
          () => vault.verifyBackup(backupBytes, generateHexKey()),
          throwsA(
            isA<BackupException>().having(
              (e) => e.code,
              'code',
              BackupErrorCode.authenticationFailed,
            ),
          ),
        );
        await db.close();
      },
    );

    test(
      'round-trips archived refs, transfer, budget, split memos, and prefs through fresh install',
      () async {
        final srcDir = Directory.systemTemp.createTempSync('ms_s12_src_');
        final dstDir = Directory.systemTemp.createTempSync('ms_s12_dst_');
        try {
          final srcVault = makeVault(srcDir, _MemoryKeyStore());
          final srcDb = await srcVault.open();
          await _seedSyntheticLedger(srcDb);
          await srcDb.category(
            null,
            'Old Hobby',
            'expense',
            'celebration',
          );
          var ledger = await srcDb.load();
          final bank = ledger.accounts.firstWhere((a) => a.name == 'Synth Bank');
          final cash = ledger.accounts.firstWhere((a) => a.name == 'Synth Cash');
          final groc = ledger.categories.firstWhere((c) => c.name == 'Groceries');
          final oldHobby = ledger.categories.firstWhere(
            (c) => c.name == 'Old Hobby',
          );
          await srcDb.save(
            Entry(
              id: 'synth-archived-split',
              kind: 'purchase',
              date: DateTime(2024, 5, 15),
              accountId: cash.id,
              amount: 15000,
              lines: [
                Line(groc.id, 10000, 'Receipt item A'),
                Line(oldHobby.id, 5000, 'Receipt item B'),
              ],
              merchant: 'Receipt Shop',
            ),
          );
          // Archive both an account and a category that remain referenced.
          await srcDb.account(cash.id, cash.name, cash.kind, archived: true);
          await srcDb.category(
            oldHobby.id,
            oldHobby.name,
            oldHobby.kind,
            oldHobby.icon,
            archived: true,
          );
          await srcDb.preferences({
            'theme_mode': 'dark',
            'compact': 'true',
            'hide_amounts': 'true',
            'custom_pref': 'portable',
          });
          ledger = await srcDb.load();
          final expectedOwned = ledger.owned;
          final expectedBankBal = ledger.balance(bank.id);
          final expectedCashBal = ledger.balance(cash.id);
          final expectedDigest = await _logicalDigest(srcDb);
          final backupBytes = await srcVault.export(srcDb, pass);
          await srcDb.close();

          // Fresh install with completely separate directory and empty KeyStore.
          final dstStore = _MemoryKeyStore();
          final dstVault = makeVault(dstDir, dstStore);
          expect(await dstVault.hasLiveDatabase(), isFalse);
          final preview = await dstVault.preview(backupBytes, pass);
          expect(preview.owned, expectedOwned);
          final restoredDb = await dstVault.replace(null);
          expect(await _logicalDigest(restoredDb), equals(expectedDigest));

          final restored = await restoredDb.load();
          expect(restored.owned, expectedOwned);
          expect(restored.balance(bank.id), expectedBankBal);
          expect(restored.balance(cash.id), expectedCashBal);
          expect(restored.prefs['theme_mode'], 'dark');
          expect(restored.prefs['compact'], 'true');
          expect(restored.prefs['hide_amounts'], 'true');
          expect(restored.prefs['custom_pref'], 'portable');
          expect(
            restored.accounts.singleWhere((a) => a.id == cash.id).archived,
            isTrue,
          );
          expect(
            restored.categories
                .singleWhere((c) => c.id == oldHobby.id)
                .archived,
            isTrue,
          );
          await restoredDb.close();
        } finally {
          for (final d in [srcDir, dstDir]) {
            if (d.existsSync()) {
              try {
                d.deleteSync(recursive: true);
              } catch (_) {}
            }
          }
        }
      },
    );
  });
}
