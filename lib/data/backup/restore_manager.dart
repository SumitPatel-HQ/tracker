/// Crash-safe restore staging, durable marker, two-rename swap, and boot
/// recovery manager implementing `docs/ARCHITECTURE.md` §4 (`T09`).
///
/// Marker file `restore_state.json` stores only phase and timestamp (zero
/// financial data, zero keys). All writes flush to disk via a temp file +
/// atomic rename.
library;

import 'dart:convert';
import 'dart:io';

import '../db/ledger_db.dart';
import 'backup_crypto.dart';

/// Durable lifecycle phases written to `restore_state.json`.
enum RestorePhase {
  validating,
  swapping,
  verifying,
  committed;

  static RestorePhase? fromName(String? value) {
    for (final phase in RestorePhase.values) {
      if (phase.name == value) return phase;
    }
    return null;
  }
}

/// Manages `.staging.sqlite`, `.rollback.sqlite`, SQLite sidecars, and the
/// durable `restore_state.json` recovery marker inside [directory].
class RestoreManager {
  RestoreManager(this.directory, {String dbFileName = 'mindful_spend.sqlite'})
    : livePath = _joinPath(directory.path, dbFileName),
      stagingPath = _joinPath(
        directory.path,
        '${_stripExtension(dbFileName)}.staging.sqlite',
      ),
      rollbackPath = _joinPath(
        directory.path,
        '${_stripExtension(dbFileName)}.rollback.sqlite',
      ),
      markerPath = _joinPath(directory.path, 'restore_state.json');

  final Directory directory;
  final String livePath;
  final String stagingPath;
  final String rollbackPath;
  final String markerPath;

  File get liveFile => File(livePath);
  File get stagingFile => File(stagingPath);
  File get rollbackFile => File(rollbackPath);
  File get markerFile => File(markerPath);

  /// Reads the current marker phase, or `null` if missing or unreadable.
  RestorePhase? readPhase() {
    if (!markerFile.existsSync()) return null;
    try {
      final decoded = jsonDecode(markerFile.readAsStringSync());
      if (decoded is! Map<Object?, Object?>) return null;
      final phase = decoded['phase'];
      return phase is String ? RestorePhase.fromName(phase) : null;
    } catch (_) {
      return null;
    }
  }

  /// Atomically writes [phase] to `restore_state.json` with `flush: true`.
  void writePhase(RestorePhase phase) {
    directory.createSync(recursive: true);
    final tmpPath = '$markerPath.tmp';
    final tmpFile = File(tmpPath);
    final payload = jsonEncode(<String, Object?>{
      'phase': phase.name,
      'updated_at_utc': DateTime.now().toUtc().millisecondsSinceEpoch,
    });
    tmpFile.writeAsStringSync(payload, flush: true);
    tmpFile.renameSync(markerPath);
  }

  /// Removes `restore_state.json` (and any leftover `.tmp`) if present.
  void clearMarker() {
    _deleteIfExists('$markerPath.tmp');
    _deleteIfExists(markerPath);
  }

  /// Deletes `-wal`, `-shm`, and `-journal` sidecars associated with [dbPath].
  static void deleteSidecars(String dbPath) {
    _deleteIfExists('$dbPath-wal');
    _deleteIfExists('$dbPath-shm');
    _deleteIfExists('$dbPath-journal');
  }

  /// Prepares a clean encrypted staging path and marks `validating`.
  void beginStaging() {
    directory.createSync(recursive: true);
    _deleteWithSidecars(stagingPath);
    writePhase(RestorePhase.validating);
  }

  /// Deletes `.staging.sqlite` (+ sidecars) and clears the marker only if a
  /// preview was in `validating`.
  void cancelStaging() {
    _deleteWithSidecars(stagingPath);
    if (readPhase() == RestorePhase.validating) {
      clearMarker();
    }
  }

  /// Resolves any interrupted restore on app startup before the live DB opens.
  ///
  /// Deterministically handles all 4 rename states under `swapping`:
  /// 1. `live` exists, `.staging` exists, `.rollback` absent -> keep `live`, delete `.staging`.
  /// 2. `live` absent, `.staging` exists, `.rollback` exists -> rename `.rollback` -> `live`, delete `.staging`.
  /// 3. `live` exists, `.staging` absent, `.rollback` exists -> verify `live`; valid -> `committed` (retain `.rollback`), invalid -> restore `.rollback`.
  /// 4. `live` absent, `.staging` absent, `.rollback` exists -> rename `.rollback` -> `live`.
  ///
  /// Under `committed`, verifies `live` and deletes `.rollback.sqlite` + marker
  /// once the clean boot succeeds.
  Future<void> recoverOnBoot({
    required Future<bool> Function(String path) verifyLive,
  }) async {
    directory.createSync(recursive: true);

    final phase = readPhase();
    final hasLive = liveFile.existsSync();
    final hasStaging = stagingFile.existsSync();
    final hasRollback = rollbackFile.existsSync();

    if (phase == null) {
      if (markerFile.existsSync()) {
        // Unreadable/corrupted marker: recover conservatively without wiping live.
        if (!hasLive && hasRollback) {
          _restoreRollback();
          _deleteWithSidecars(stagingPath);
        } else if (hasStaging) {
          _deleteWithSidecars(stagingPath);
        }
        clearMarker();
      } else {
        if (!hasLive && hasRollback) {
          _restoreRollback();
        }
        if (hasStaging) {
          _deleteWithSidecars(stagingPath);
        }
      }
      return;
    }

    switch (phase) {
      case RestorePhase.validating:
        _deleteWithSidecars(stagingPath);
        clearMarker();
      case RestorePhase.swapping:
        await _recoverSwapping(
          hasLive: hasLive,
          hasStaging: hasStaging,
          hasRollback: hasRollback,
          verifyLive: verifyLive,
        );
      case RestorePhase.verifying:
        if (!hasLive && hasRollback) {
          _restoreRollback();
          _deleteWithSidecars(stagingPath);
          clearMarker();
        } else if (hasLive) {
          final ok = await verifyLive(livePath);
          if (ok) {
            _deleteWithSidecars(stagingPath);
            writePhase(RestorePhase.committed);
          } else if (hasRollback) {
            _restoreRollback();
            _deleteWithSidecars(stagingPath);
            clearMarker();
          } else {
            throw const BackupException(
              BackupErrorCode.recoveryFailed,
              'Restored database failed verification and no rollback exists.',
            );
          }
        } else {
          _deleteWithSidecars(stagingPath);
          clearMarker();
        }
      case RestorePhase.committed:
        if (hasLive) {
          final ok = await verifyLive(livePath);
          if (ok) {
            _deleteWithSidecars(stagingPath);
            _deleteWithSidecars(rollbackPath);
            clearMarker();
          } else if (hasRollback) {
            _restoreRollback();
            _deleteWithSidecars(stagingPath);
            clearMarker();
          } else {
            throw const BackupException(
              BackupErrorCode.recoveryFailed,
              'Database failed verification and no rollback exists.',
            );
          }
        } else if (hasRollback) {
          _restoreRollback();
          _deleteWithSidecars(stagingPath);
          clearMarker();
        } else {
          _deleteWithSidecars(stagingPath);
          clearMarker();
        }
    }
  }

  Future<void> _recoverSwapping({
    required bool hasLive,
    required bool hasStaging,
    required bool hasRollback,
    required Future<bool> Function(String path) verifyLive,
  }) async {
    if (hasLive && hasStaging && !hasRollback) {
      // State 1: swap had not moved live yet -> keep live, discard staging.
      _deleteWithSidecars(stagingPath);
      clearMarker();
      return;
    }
    if (!hasLive && hasStaging && hasRollback) {
      // State 2: live moved to rollback, staging not yet moved -> abort swap.
      _restoreRollback();
      _deleteWithSidecars(stagingPath);
      clearMarker();
      return;
    }
    if (hasLive && !hasStaging && hasRollback) {
      // State 3: both renames completed before crash -> verify live.
      final ok = await verifyLive(livePath);
      if (ok) {
        writePhase(RestorePhase.committed);
      } else {
        _restoreRollback();
        clearMarker();
      }
      return;
    }
    if (!hasLive && !hasStaging && hasRollback) {
      // State 4: only rollback survived -> restore rollback.
      _restoreRollback();
      clearMarker();
      return;
    }

    // Defensive handling for unusual combinations (e.g., all 3 present).
    if (hasStaging) {
      _deleteWithSidecars(stagingPath);
    }
    if (hasLive && hasRollback) {
      final ok = await verifyLive(livePath);
      if (ok) {
        writePhase(RestorePhase.committed);
      } else {
        _restoreRollback();
        clearMarker();
      }
      return;
    }
    if (!hasLive && hasRollback) {
      _restoreRollback();
    }
    clearMarker();
  }

  /// Flushes/closes [liveDb], executes the durable two-rename swap from
  /// `.staging.sqlite` into `live.sqlite`, opens and verifies the restored DB,
  /// and transitions the marker to `committed` while retaining `.rollback.sqlite`
  /// until the next clean boot.
  ///
  /// On failure after swap begins, rolls back to `.rollback.sqlite` before
  /// throwing [BackupException].
  Future<LedgerDb> commitStaging({
    required LedgerDb? liveDb,
    required Future<LedgerDb> Function(String path) openNewDb,
    required Future<void> Function(LedgerDb db) verifyOpenedDb,
    Future<void> Function()? onPromotedKey,
  }) async {
    if (readPhase() != RestorePhase.validating || !stagingFile.existsSync()) {
      throw const BackupException(
        BackupErrorCode.noStagingPreview,
        'No validated restore preview is ready to commit.',
      );
    }

    if (liveDb != null) {
      try {
        final result = await liveDb
            .customSelect('PRAGMA wal_checkpoint(TRUNCATE)')
            .getSingle();
        if (result.read<int>('busy') != 0) {
          throw const BackupException(
            BackupErrorCode.swapFailed,
            'Ledger is busy.',
          );
        }
      } finally {
        await liveDb.close();
      }
    }
    final wal = File('$livePath-wal');
    if (wal.existsSync() && wal.lengthSync() > 0) {
      throw const BackupException(
        BackupErrorCode.swapFailed,
        'Unflushed changes remain.',
      );
    }

    deleteSidecars(stagingPath);
    writePhase(RestorePhase.swapping);

    // Clear any leftover rollback from a prior committed restore before rotating live.
    _deleteWithSidecars(rollbackPath);

    var movedLiveToRollback = false;
    var movedStagingToLive = false;
    try {
      if (liveFile.existsSync()) {
        deleteSidecars(livePath);
        liveFile.renameSync(rollbackPath);
        movedLiveToRollback = true;
      }

      deleteSidecars(livePath);
      stagingFile.renameSync(livePath);
      movedStagingToLive = true;

      writePhase(RestorePhase.verifying);

      final restored = await openNewDb(livePath);
      try {
        await verifyOpenedDb(restored);
      } catch (_) {
        await restored.close();
        rethrow;
      }

      if (onPromotedKey != null) {
        await onPromotedKey();
      }

      writePhase(RestorePhase.committed);
      return restored;
    } catch (error) {
      // Deterministic rollback on any swap or post-swap verification error.
      if (movedStagingToLive) {
        _deleteWithSidecars(livePath);
      }
      if (movedLiveToRollback && rollbackFile.existsSync()) {
        deleteSidecars(livePath);
        rollbackFile.renameSync(livePath);
      }
      _deleteWithSidecars(stagingPath);
      clearMarker();
      if (error is BackupException) rethrow;
      throw const BackupException(
        BackupErrorCode.swapFailed,
        'Failed to commit restored database; original database retained.',
      );
    }
  }

  void _restoreRollback() {
    _deleteWithSidecars(livePath);
    if (rollbackFile.existsSync()) {
      deleteSidecars(rollbackPath);
      rollbackFile.renameSync(livePath);
    }
  }
}

void _deleteIfExists(String path) {
  final file = File(path);
  if (file.existsSync()) {
    file.deleteSync();
  }
}

void _deleteWithSidecars(String dbPath) {
  RestoreManager.deleteSidecars(dbPath);
  _deleteIfExists(dbPath);
}

String _stripExtension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  return dot > 0 ? fileName.substring(0, dot) : fileName;
}

String _joinPath(String dir, String child) {
  final sep = Platform.pathSeparator;
  return dir.endsWith(sep) ? '$dir$child' : '$dir$sep$child';
}
