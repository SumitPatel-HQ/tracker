/// Encrypted local vault, KeyStore-backed DEK management, device lock
/// authentication, and crash-safe backup/restore coordination for Mindful Spend.
///
/// Implements `TKT-003`, `TKT-003b`, and `TKT-017` per `docs/ARCHITECTURE.md` §4,
/// `docs/TECH_STACK.md`, and `docs/DATABASE.md`.
///
/// Security guarantees:
/// - 256-bit random DEK stored in platform secure storage (`resetOnError: false`).
/// - Live and staging SQLite files are encrypted via `sqlite3` v3 `sqlite3mc`.
/// - Portable backups use `Argon2id` + `XChaCha20-Poly1305` (`BackupCrypto`).
/// - Zero plaintext SQLite/JSON written to disk; zero secrets/data logged.
/// - Never silently wipes or falls back to an empty DB on key or open failure.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../data/backup/backup_crypto.dart';
import '../data/backup/backup_snapshot.dart';
import '../data/backup/restore_manager.dart';
import '../data/db/ledger_db.dart';
import '../domain/ledger.dart';

export '../data/backup/backup_crypto.dart'
    show
        Argon2idParams,
        BackupCrypto,
        BackupErrorCode,
        BackupException,
        maxBackupImportBytes,
        readBoundedBytes;
export '../data/backup/restore_manager.dart' show RestoreManager, RestorePhase;

/// Error categories raised by [Vault] lifecycle and key-management operations.
enum VaultErrorCode { missingKey, invalidKey, databaseOpenFailed }

/// Typed exception whose [message] never exposes keys, paths, or user data.
class VaultException implements Exception {
  const VaultException(this.code, this.message);

  final VaultErrorCode code;
  final String message;

  @override
  String toString() => 'VaultException(${code.name}): $message';
}

/// Minimal secure-storage port for the live and staging 256-bit database keys.
abstract interface class VaultKeyStore {
  Future<String?> readLiveKey();
  Future<void> writeLiveKey(String hexKey);
  Future<void> deleteLiveKey();

  Future<String?> readStagingKey();
  Future<void> writeStagingKey(String hexKey);
  Future<void> deleteStagingKey();
}

/// Production [VaultKeyStore] backed by `flutter_secure_storage`.
///
/// Uses `resetOnError: false` on Android so KeyStore errors fail loudly
/// instead of silently erasing the database encryption key.
class FlutterSecureStorageKeyStore implements VaultKeyStore {
  FlutterSecureStorageKeyStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: false),
          );

  static const String _liveKeyName = 'mindful_spend.db_dek.v1';
  static const String _stagingKeyName = 'mindful_spend.staging_dek.v1';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readLiveKey() => _storage.read(key: _liveKeyName);

  @override
  Future<void> writeLiveKey(String hexKey) =>
      _storage.write(key: _liveKeyName, value: hexKey);

  @override
  Future<void> deleteLiveKey() => _storage.delete(key: _liveKeyName);

  @override
  Future<String?> readStagingKey() => _storage.read(key: _stagingKeyName);

  @override
  Future<void> writeStagingKey(String hexKey) =>
      _storage.write(key: _stagingKeyName, value: hexKey);

  @override
  Future<void> deleteStagingKey() => _storage.delete(key: _stagingKeyName);
}

/// Minimal local device authentication port wrapping `local_auth`.
abstract interface class VaultAuthDriver {
  Future<bool> authenticate({required String reason});
}

/// Production [VaultAuthDriver] accepting biometrics or device PIN/passcode.
class LocalAuthDriver implements VaultAuthDriver {
  LocalAuthDriver([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> authenticate({required String reason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException catch (error) {
      if (error.code == LocalAuthExceptionCode.noCredentialsSet) {
        throw const NoDeviceCredentials();
      }
      return false;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }
}

class NoDeviceCredentials implements Exception {
  const NoDeviceCredentials();
}

final RegExp _hexKeyPattern = RegExp(r'^[0-9a-f]{64}$');

/// Generates a cryptographically random 256-bit key as 64 lowercase hex chars.
String generateHexKey() {
  final rng = math.Random.secure();
  final buffer = StringBuffer();
  for (var i = 0; i < 32; i++) {
    buffer.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

void _validateHexKey(String key) {
  if (!_hexKeyPattern.hasMatch(key)) {
    throw const VaultException(
      VaultErrorCode.invalidKey,
      'Stored database encryption key format is invalid.',
    );
  }
}

/// Opens a SQLite3MultipleCiphers-encrypted Drift database at [file].
LedgerDb _openEncryptedLedgerDb(
  File file,
  String hexKey, {
  bool enableWal = true,
}) {
  _validateHexKey(hexKey);
  final executor = NativeDatabase(
    file,
    logStatements: false,
    setup: (Database raw) {
      raw.execute("PRAGMA key = \"x'$hexKey'\";");
      // Fail immediately on wrong key or corrupt/non-encrypted DB before any writes.
      raw.select('SELECT count(*) FROM sqlite_master;');
      raw.execute('PRAGMA foreign_keys = ON;');
      if (enableWal) {
        raw.execute('PRAGMA journal_mode = WAL;');
      }
    },
  );
  return LedgerDb(executor);
}

/// Main security and recovery facade used by `Session` and restore UI flows.
class Vault {
  Vault({
    Directory? directory,
    VaultKeyStore? keyStore,
    VaultAuthDriver? authDriver,
    BackupCrypto? crypto,
    this.dbFileName = 'mindful_spend.sqlite',
  }) : _directoryOverride = directory,
       _keyStore = keyStore ?? FlutterSecureStorageKeyStore(),
       _authDriver = authDriver ?? LocalAuthDriver(),
       _crypto = crypto ?? const BackupCrypto();

  final Directory? _directoryOverride;
  final VaultKeyStore _keyStore;
  final VaultAuthDriver _authDriver;
  final BackupCrypto _crypto;
  final String dbFileName;

  bool _stagingUsesTempKey = false;

  Future<RestoreManager> _manager() async {
    final dir = _directoryOverride ?? await getApplicationSupportDirectory();
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return RestoreManager(dir, dbFileName: dbFileName);
  }

  /// Resolves any interrupted restore, ensures the live DEK exists (creating
  /// one only when no DB file exists), and opens the encrypted [LedgerDb].
  ///
  /// Throws [VaultException] if an existing database has a missing/invalid key
  /// or fails to open — never silently wipes or falls back to an empty ledger.
  Future<LedgerDb> open() async {
    final manager = await _manager();
    var liveKey = await _keyStore.readLiveKey();
    final stagingKey = await _keyStore.readStagingKey();
    final phase = manager.readPhase();

    if (liveKey != null) {
      _validateHexKey(liveKey);
    }
    if (stagingKey != null) {
      _validateHexKey(stagingKey);
    }

    // If a restore using a fresh staging key crashed right before key promotion,
    // verify the swapped live DB against stagingKey and complete promotion.
    if (liveKey == null &&
        stagingKey != null &&
        manager.liveFile.existsSync() &&
        !manager.stagingFile.existsSync() &&
        phase != RestorePhase.validating) {
      if (await _verifyFile(manager.livePath, stagingKey)) {
        await _keyStore.writeLiveKey(stagingKey);
        await _keyStore.deleteStagingKey();
        liveKey = stagingKey;
      } else {
        // A transient open failure must not destroy the only recovery key.
        throw const VaultException(
          VaultErrorCode.databaseOpenFailed,
          'Interrupted restore could not be verified.',
        );
      }
    }

    await manager.recoverOnBoot(
      verifyLive: (path) async {
        if (liveKey == null) return false;
        return _verifyFile(path, liveKey);
      },
    );

    // Clean up any abandoned staging key once validating phase is gone.
    if (manager.readPhase() == null && stagingKey != null) {
      await _keyStore.deleteStagingKey();
    }

    final liveExists = manager.liveFile.existsSync();
    if (liveKey == null) {
      if (liveExists) {
        throw const VaultException(
          VaultErrorCode.missingKey,
          'Encryption key is missing for the existing ledger database.',
        );
      }
      liveKey = generateHexKey();
      await _keyStore.writeLiveKey(liveKey);
    }

    LedgerDb? db;
    try {
      db = _openEncryptedLedgerDb(manager.liveFile, liveKey);
      // Trigger schema v1 creation on first boot and verify integrity.
      await db.load();
      await verifyLedgerDbIntegrity(db);
      return db;
    } on VaultException {
      if (db != null) await db.close();
      rethrow;
    } on BackupException {
      if (db != null) await db.close();
      throw const VaultException(
        VaultErrorCode.databaseOpenFailed,
        'Ledger database failed integrity verification.',
      );
    } catch (_) {
      if (db != null) await db.close();
      throw const VaultException(
        VaultErrorCode.databaseOpenFailed,
        'Unable to open the encrypted ledger database.',
      );
    }
  }

  /// Prompts the user using device biometrics or device PIN/pattern/passcode.
  ///
  /// Returns `false` safely when cancelled, failed, or unsupported (e.g., on a
  /// device without a lock screen configured).
  Future<bool> authenticate() {
    return _authDriver.authenticate(
      reason: 'Unlock Mindful Spend to view your ledger.',
    );
  }

  /// Exports a consistent snapshot of [db] encrypted with [passphrase] using
  /// versioned `Argon2id` + `XChaCha20-Poly1305`.
  ///
  /// Never writes plaintext or backup bytes to disk.
  Future<Uint8List> export(LedgerDb db, String passphrase) async {
    final snapshot = await exportLedgerSnapshot(db);
    return _crypto.encryptEnvelope(snapshot, passphrase);
  }

  /// Decrypts [bytes] with [passphrase] in memory, validates schema and V1.0
  /// accounting invariants into an **encrypted** `.staging.sqlite` file, and
  /// returns the validated [Ledger] preview.
  ///
  /// Works even when the live DEK is missing (e.g., fresh reinstall or cleared
  /// KeyStore) by generating a separate random staging key in secure storage
  /// without mutating the live key until [replace] succeeds.
  Future<Ledger> preview(Uint8List bytes, String passphrase) async {
    final envelope = await _crypto.decryptEnvelope(bytes, passphrase);
    final manager = await _manager();

    // Reuse the active live DEK when available; otherwise allocate an isolated
    // staging key in secure storage so recovery works with a missing live DEK.
    final liveKey = await _keyStore.readLiveKey();
    final String stagingKey;
    final bool usesTempKey;
    if (liveKey != null) {
      _validateHexKey(liveKey);
      stagingKey = liveKey;
      usesTempKey = false;
      await _keyStore.deleteStagingKey();
    } else {
      stagingKey = generateHexKey();
      await _keyStore.writeStagingKey(stagingKey);
      usesTempKey = true;
    }

    manager.beginStaging();
    LedgerDb? stagingDb;
    try {
      stagingDb = _openEncryptedLedgerDb(manager.stagingFile, stagingKey);
      final ledger = await validateAndImportSnapshot(stagingDb, envelope);
      await stagingDb.customStatement('PRAGMA wal_checkpoint(TRUNCATE);');
      await stagingDb.close();
      stagingDb = null;
      RestoreManager.deleteSidecars(manager.stagingPath);
      _stagingUsesTempKey = usesTempKey;
      return ledger;
    } catch (error) {
      if (stagingDb != null) {
        try {
          await stagingDb.close();
        } catch (_) {}
      }
      manager.cancelStaging();
      if (usesTempKey) {
        await _keyStore.deleteStagingKey();
      }
      _stagingUsesTempKey = false;
      if (error is BackupException || error is VaultException) rethrow;
      throw const BackupException(
        BackupErrorCode.stagingCorrupt,
        'Failed to stage and validate decrypted backup.',
      );
    }
  }

  /// Atomically commits the confirmed preview staged by [preview], replacing
  /// [live] with crash-recovery rollback protection (`.rollback.sqlite` is
  /// retained until the next clean [open]).
  ///
  /// Returns the newly opened and verified [LedgerDb].
  Future<LedgerDb> replace(LedgerDb? live) async {
    final manager = await _manager();
    final liveKey = await _keyStore.readLiveKey();
    final pendingStagingKey = await _keyStore.readStagingKey();

    final bool promotingTempKey =
        _stagingUsesTempKey || (liveKey == null && pendingStagingKey != null);
    final String? targetKey = promotingTempKey ? pendingStagingKey : liveKey;

    if (targetKey == null) {
      throw const BackupException(
        BackupErrorCode.noStagingPreview,
        'No encryption key is available for the staged restore.',
      );
    }
    _validateHexKey(targetKey);

    try {
      final restored = await manager.commitStaging(
        liveDb: live,
        openNewDb: (path) async =>
            _openEncryptedLedgerDb(File(path), targetKey),
        verifyOpenedDb: (db) async {
          await verifyLedgerDbIntegrity(db);
          await db.load();
        },
        onPromotedKey: promotingTempKey
            ? () async {
                await _keyStore.writeLiveKey(targetKey);
                await _keyStore.deleteStagingKey();
              }
            : null,
      );
      _stagingUsesTempKey = false;
      return restored;
    } catch (_) {
      // Leave live key untouched on failure; clean up only if staging vanished.
      if (manager.readPhase() == null && promotingTempKey) {
        await _keyStore.deleteStagingKey();
        _stagingUsesTempKey = false;
      }
      rethrow;
    }
  }

  /// Cancels any active restore preview and deletes `.staging.sqlite` plus any
  /// pending isolated staging key.
  Future<void> cancel() async {
    final manager = await _manager();
    manager.cancelStaging();
    await _keyStore.deleteStagingKey();
    _stagingUsesTempKey = false;
  }

  /// Returns `true` when an encrypted live database file exists on disk.
  Future<bool> hasLiveDatabase() async {
    final manager = await _manager();
    return manager.liveFile.existsSync();
  }

  /// Reads the raw encrypted live database bytes for recovery preservation
  /// before replacing an unreadable ledger. Returns `null` if no live file
  /// exists on disk.
  Future<Uint8List?> readEncryptedLiveRecoveryBytes() async {
    final manager = await _manager();
    if (!manager.liveFile.existsSync()) return null;
    return readBoundedBytes(manager.liveFile.openRead());
  }

  /// Verifies an encrypted MSB backup archive against an isolated in-memory
  /// database without touching live, staging, rollback, or KeyStore state.
  Future<Ledger> verifyBackup(Uint8List bytes, String passphrase) async {
    final envelope = await _crypto.decryptEnvelope(bytes, passphrase);
    final checkDb = LedgerDb(NativeDatabase.memory());
    try {
      return await validateAndImportSnapshot(checkDb, envelope);
    } finally {
      await checkDb.close();
    }
  }

  Future<bool> _verifyFile(String path, String hexKey) async {
    if (!File(path).existsSync()) return false;
    LedgerDb? checkDb;
    try {
      checkDb = _openEncryptedLedgerDb(File(path), hexKey, enableWal: false);
      await verifyLedgerDbIntegrity(checkDb);
      await checkDb.load();
      return true;
    } catch (_) {
      return false;
    } finally {
      if (checkDb != null) {
        try {
          await checkDb.close();
        } catch (_) {}
      }
    }
  }
}
