/// Physical-device integration tests for Stage 0 gates (`G-03`, `G-05`, `T09`).
///
/// Uses synthetic INR data only. Run on a connected Android device (e.g.,
/// Galaxy A16) via:
///   `flutter test integration_test/vault_test.dart`
library;

import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mindful_spend/data/backup/backup_snapshot.dart';
import 'package:mindful_spend/domain/ledger.dart';
import 'package:mindful_spend/platform/vault.dart';
import 'package:sqlite3/sqlite3.dart';

const List<int> _sqliteMagic = <int>[
  0x53,
  0x51,
  0x4C,
  0x69,
  0x74,
  0x65,
  0x20,
  0x66,
  0x6F,
  0x72,
  0x6D,
  0x61,
  0x74,
  0x20,
  0x33,
  0x00,
];

class _DeviceTestKeyStore implements VaultKeyStore {
  final store = const FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
  );
  final key = newId();
  @override
  Future<String?> readLiveKey() => store.read(key: key);
  @override
  Future<void> writeLiveKey(String hexKey) =>
      store.write(key: key, value: hexKey);
  @override
  Future<void> deleteLiveKey() => store.delete(key: key);
  @override
  Future<String?> readStagingKey() => store.read(key: '$key-stage');
  @override
  Future<void> writeStagingKey(String hexKey) =>
      store.write(key: '$key-stage', value: hexKey);
  @override
  Future<void> deleteStagingKey() => store.delete(key: '$key-stage');
  Future<void> clear() async {
    await deleteLiveKey();
    await deleteStagingKey();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('G-03 & T09: on-device sqlite3mc encryption and backup restore', (
    tester,
  ) async {
    final tempDir = await Directory.systemTemp.createTemp('ms_it_vault_');
    final keyStore = _DeviceTestKeyStore();
    final freshStore = _DeviceTestKeyStore();
    final pass = generateHexKey();
    final vault = Vault(
      directory: tempDir,
      keyStore: keyStore,
      // Use default OWASP Argon2id parameters on device to exercise G-05 cost.
      crypto: const BackupCrypto(),
    );

    try {
      var db = await vault.open();
      await db.setup('Synth A16 Bank', 'bank', 1000000, 1);
      final ledger = await db.load();
      final bank = ledger.accounts.single;
      final groc = ledger.categories.firstWhere((c) => c.name == 'Groceries');
      await db.save(
        Entry(
          id: 'it-purchase-1',
          kind: 'purchase',
          date: DateTime(2024, 5, 10),
          accountId: bank.id,
          amount: 245000,
          lines: [Line(groc.id, 245000)],
          merchant: 'Synthetic Store',
        ),
      );
      final expected = (await exportLedgerSnapshot(db))['tables'];
      final backupBytes = await vault.export(db, pass);
      await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE);');
      await db.close();

      // G-03(a): Raw header is encrypted.
      final dbFile = File(
        '${tempDir.path}${Platform.pathSeparator}mindful_spend.sqlite',
      );
      final header = await dbFile.openRead(0, 16).expand((c) => c).toList();
      expect(header, isNot(equals(_sqliteMagic)));

      // G-03(b): Keyless open fails.
      final keyless = sqlite3.open(dbFile.path);
      try {
        expect(
          () => keyless.select('SELECT count(*) FROM sqlite_master;'),
          throwsA(isA<SqliteException>()),
        );
      } finally {
        keyless.close();
      }

      // G-03(c): Keyed reopen succeeds.
      db = await vault.open();
      expect((await exportLedgerSnapshot(db))['tables'], equals(expected));
      await db.close();

      // G-05 / T09: Restore under a fresh missing-DEK vault directory.
      final freshDir = await Directory.systemTemp.createTemp('ms_it_fresh_');
      try {
        final freshVault = Vault(
          directory: freshDir,
          keyStore: freshStore,
          crypto: const BackupCrypto(),
        );
        final preview = await freshVault.preview(backupBytes, pass);
        expect(preview.owned, 755000);
        final restored = await freshVault.replace(null);
        expect(
          (await exportLedgerSnapshot(restored))['tables'],
          equals(expected),
        );
        await restored.close();
      } finally {
        await freshDir.delete(recursive: true);
      }
    } finally {
      await keyStore.clear();
      await freshStore.clear();
      await tempDir.delete(recursive: true);
    }
  });
}
