import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, listEquals;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:share_plus/share_plus.dart';

import '../platform/vault_platform.dart';
import 'calendar_format_settings.dart';
import 'common.dart';

/// Abstraction over platform file picker and share APIs for [DataPage].
///
/// Production code uses [PlatformDataBackupAdapter]; widget tests may supply
/// a fake to exercise oversize streams, picker cancellation, write failures,
/// and pre-restore verification without invoking native plugins.
abstract interface class DataBackupAdapter {
  /// Lets the user choose one backup file, returning its known length (when
  /// available) and byte stream, or `null` if cancelled.
  Future<PickedBackupFile?> pickBackup();

  /// Saves [bytes] to a user-selected document, returning its [Uri] or `null`
  /// if cancelled.
  Future<Uri?> saveFile({required String fileName, required Uint8List bytes});

  /// Shares [bytes] via the system share sheet. Returns `true` on success.
  Future<bool> shareFile({required String fileName, required Uint8List bytes});

  /// Reads back a saved document for verification (`file://` directly, or
  /// `content://` via the Android `backup_io` channel). Returns `null` when
  /// read-back is unavailable; callers must treat `null` or errors as a failed
  /// verification.
  Future<Uint8List?> readSavedFile(Uri uri);
}

class PickedBackupFile {
  const PickedBackupFile({required this.length, required this.openStream});

  final Future<int?> Function() length;
  final Stream<Uint8List> Function() openStream;
}

class PlatformDataBackupAdapter implements DataBackupAdapter {
  const PlatformDataBackupAdapter();

  static const backupIoChannel = MethodChannel(
    'com.mindfulspend.mindful_spend/backup_io',
  );

  @override
  Future<PickedBackupFile?> pickBackup() async {
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return null;
    final file = files.single;
    return PickedBackupFile(
      length: file.length,
      openStream: file.readAsByteStream,
    );
  }

  @override
  Future<Uri?> saveFile({required String fileName, required Uint8List bytes}) {
    return FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/octet-stream',
    );
  }

  @override
  Future<bool> shareFile({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'application/octet-stream')],
        fileNameOverrides: [fileName],
      ),
    );
    return result.status == ShareResultStatus.success;
  }

  @override
  Future<Uint8List?> readSavedFile(Uri uri) async {
    if (uri.scheme == 'file') {
      final file = File.fromUri(uri);
      if (!file.existsSync()) {
        throw const FileSystemException('Saved backup file could not be read.');
      }
      return readBoundedBytes(file.openRead());
    }
    if (uri.scheme == 'content' &&
        defaultTargetPlatform == TargetPlatform.android) {
      return backupIoChannel.invokeMethod<Uint8List>('readDocument', {
        'uri': uri.toString(),
        'maxBytes': maxBackupImportBytes,
      });
    }
    return null;
  }
}

class DataPage extends StatefulWidget {
  const DataPage(
    this.s, {
    super.key,
    this.adapter = const PlatformDataBackupAdapter(),
  });

  final Session s;
  final DataBackupAdapter adapter;

  @override
  State<DataPage> createState() => _DataPageState();
}

class _DataPageState extends State<DataPage> {
  final backupPassword = TextEditingController();
  final backupConfirm = TextEditingController();
  final restorePassword = TextEditingController();

  bool busy = false;
  String? status;
  bool statusIsError = false;

  @override
  void dispose() {
    backupPassword.dispose();
    backupConfirm.dispose();
    restorePassword.dispose();
    super.dispose();
  }

  void _setStatus(String? text, {bool error = false}) {
    status = text;
    statusIsError = error;
  }

  bool _isValidExportPassphrase(String pass, String confirmation) =>
      pass.trim().length >= 12 && pass == confirmation;

  Future<void> _exportBackup(String action) async {
    if (busy) return;
    final s = widget.s;
    final pass = backupPassword.text;
    if (!_isValidExportPassphrase(pass, backupConfirm.text)) {
      setState(
        () => _setStatus(
          'Use a passphrase with at least 12 characters and confirm it below.',
          error: true,
        ),
      );
      return;
    }

    setState(() {
      busy = true;
      _setStatus(null);
    });
    try {
      final bytes = await s.vault.export(s.db!, pass);
      final name = 'mindful-${DateTime.now().millisecondsSinceEpoch}.msb';
      if (action == 'share') {
        final shared = await widget.adapter.shareFile(
          fileName: name,
          bytes: bytes,
        );
        if (!shared) {
          _setStatus('Backup share cancelled.');
          return;
        }
      } else {
        final saved = await widget.adapter.saveFile(
          fileName: name,
          bytes: bytes,
        );
        if (saved == null) {
          _setStatus('Backup save cancelled.');
          return;
        }
      }
      await s.preference(
        'last_backup_at_utc',
        DateTime.now().toUtc().toIso8601String(),
      );
      _setStatus('Encrypted backup created.');
    } catch (_) {
      _setStatus(
        'Could not create a backup. Check storage and try again.',
        error: true,
      );
    } finally {
      backupPassword.clear();
      backupConfirm.clear();
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String?> _promptPreRestorePassphrase() {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _PreRestorePassphraseDialog(),
    );
  }

  Future<Uint8List?> _readAndVerifySavedFile({
    required Uri savedUri,
    required Uint8List expectedBytes,
    required String failureMessage,
  }) async {
    final Uint8List? readBack;
    try {
      readBack = await widget.adapter.readSavedFile(savedUri);
    } catch (_) {
      _setStatus(failureMessage, error: true);
      return null;
    }
    if (readBack == null || !listEquals(readBack, expectedBytes)) {
      _setStatus(failureMessage, error: true);
      return null;
    }
    return readBack;
  }

  Future<bool> _saveAndVerifyPreRestoreBackup(Session s) async {
    final prePass = await _promptPreRestorePassphrase();
    if (prePass == null) {
      _setStatus(
        'Restore cancelled. Your current ledger was not replaced.',
      );
      return false;
    }

    final Uint8List preBytes = await s.vault.export(s.db!, prePass);
    final preName =
        'mindful-pre-restore-${DateTime.now().millisecondsSinceEpoch}.msb';
    final savedUri = await widget.adapter.saveFile(
      fileName: preName,
      bytes: preBytes,
    );
    if (savedUri == null) {
      _setStatus(
        'Pre-restore backup cancelled. Your current ledger was not replaced.',
      );
      return false;
    }

    final verifiedBytes = await _readAndVerifySavedFile(
      savedUri: savedUri,
      expectedBytes: preBytes,
      failureMessage:
          'Pre-restore backup verification failed. Your current ledger was not replaced.',
    );
    if (verifiedBytes == null) return false;
    await s.vault.verifyBackup(verifiedBytes, prePass);
    return true;
  }

  Future<bool> _saveAndVerifyUnreadableRecovery(Session s) async {
    final rawBytes = await s.vault.readEncryptedLiveRecoveryBytes();
    if (rawBytes == null) return true;
    if (!mounted) return false;
    final proceed = await confirm(
      context,
      'Save recovery copy first',
      'An unreadable encrypted ledger file exists on this device. Save a recovery copy before replacing it.',
      'Save recovery copy',
    );
    if (!proceed) {
      _setStatus('Restore cancelled. Existing encrypted data was kept.');
      return false;
    }
    final name =
        'mindful-recovery-${DateTime.now().millisecondsSinceEpoch}.sqlite.enc';
    final savedUri = await widget.adapter.saveFile(
      fileName: name,
      bytes: rawBytes,
    );
    if (savedUri == null) {
      _setStatus(
        'Recovery copy cancelled. Existing encrypted data was kept.',
      );
      return false;
    }
    final verifiedBytes = await _readAndVerifySavedFile(
      savedUri: savedUri,
      expectedBytes: rawBytes,
      failureMessage:
          'Recovery copy verification failed. Existing encrypted data was kept.',
    );
    return verifiedBytes != null;
  }

  Future<void> _restoreBackup() async {
    if (busy) return;
    final s = widget.s;
    final pass = restorePassword.text;
    if (pass.isEmpty) {
      setState(
        () => _setStatus(
          'Enter the passphrase for the backup you want to restore.',
          error: true,
        ),
      );
      return;
    }

    setState(() {
      busy = true;
      _setStatus(null);
    });
    var staged = false;
    try {
      final picked = await widget.adapter.pickBackup();
      if (picked == null) {
        _setStatus('Restore cancelled.');
        return;
      }

      final knownLength = await picked.length();
      if (knownLength != null && knownLength > maxBackupImportBytes) {
        _setStatus(
          'Backup file exceeds the 64 MiB limit.',
          error: true,
        );
        return;
      }

      final bytes = await readBoundedBytes(picked.openStream());
      final stagedRevision = s.revision;
      final preview = await s.vault.preview(bytes, pass);
      staged = true;

      final b = s.book;
      final calendar = CalendarFormatPreferences.fromPrefs(b?.prefs ?? {});
      final hasLiveLedger = b != null && b.accounts.isNotEmpty && !s.failed;
      final range = preview.entries.isEmpty
          ? 'No transactions'
          : '${calendar.dateLabel(preview.entries.last.date)} – ${calendar.dateLabel(preview.entries.first.date)}';
      final consequence = hasLiveLedger
          ? 'Your current ledger will be replaced after saving and verifying an encrypted pre-restore backup.'
          : s.failed
              ? 'The unreadable ledger on this device will be replaced after saving a recovery copy.'
              : 'This backup will be loaded as your ledger.';
      final details =
          '$range\n${preview.accounts.length} accounts · ${preview.entries.length} transactions\nOwned balance ${s.show(preview.owned)}\n\n$consequence';

      if (!mounted ||
          !await confirm(
            context,
            'Replace this ledger?',
            details,
            hasLiveLedger ? 'Continue' : 'Restore',
          )) {
        await s.vault.cancel();
        staged = false;
        _setStatus('Restore cancelled.');
        return;
      }

      if (hasLiveLedger && s.revision != stagedRevision) {
        await s.vault.cancel();
        staged = false;
        _setStatus(
          'Your ledger changed during review. Stage the backup again.',
          error: true,
        );
        return;
      }

      if (hasLiveLedger) {
        final saved = await _saveAndVerifyPreRestoreBackup(s);
        if (!saved) {
          await s.vault.cancel();
          staged = false;
          return;
        }
      } else if (s.failed && await s.vault.hasLiveDatabase()) {
        final saved = await _saveAndVerifyUnreadableRecovery(s);
        if (!saved) {
          await s.vault.cancel();
          staged = false;
          return;
        }
      }

      if (hasLiveLedger && s.revision != stagedRevision) {
        await s.vault.cancel();
        staged = false;
        _setStatus(
          'Your ledger changed during backup. Stage the restore again.',
          error: true,
        );
        return;
      }

      await s.replaceFromStaging(expectedRevision: stagedRevision);
      staged = false;
      _setStatus('Ledger restored from encrypted backup.');
      if (mounted) GoRouter.maybeOf(context)?.go('/home');
    } on StaleLedgerException {
      if (staged) await s.vault.cancel();
      _setStatus(
        'Your ledger changed during review. Stage the backup again.',
        error: true,
      );
    } on BackupException catch (e) {
      if (staged) await s.vault.cancel();
      _setStatus(_backupErrorMessage(e.code), error: true);
    } catch (_) {
      if (staged) await s.vault.cancel();
      _setStatus(
        'Restore failed. Check the file, passphrase, and storage, then try again.',
        error: true,
      );
    } finally {
      restorePassword.clear();
      if (mounted) setState(() => busy = false);
    }
  }

  String _backupErrorMessage(BackupErrorCode code) => switch (code) {
    BackupErrorCode.invalidPassphrase => 'Enter a valid backup passphrase.',
    BackupErrorCode.authenticationFailed =>
      'Could not unlock backup. Check the file and passphrase.',
    BackupErrorCode.invalidFormat =>
      'Backup file is invalid, truncated, or exceeds 64 MiB.',
    BackupErrorCode.unsupportedVersion =>
      'This backup version is not supported by this app.',
    BackupErrorCode.invalidParameters =>
      'Backup security parameters are not supported.',
    BackupErrorCode.invalidPayload =>
      'Backup data failed integrity checks. Your current ledger was kept.',
    BackupErrorCode.noStagingPreview =>
      'No validated backup is staged. Choose the backup again.',
    BackupErrorCode.stagingCorrupt =>
      'Could not verify staged backup data. Your current ledger was kept.',
    BackupErrorCode.swapFailed =>
      'Restore could not be completed. Your previous ledger was kept.',
    BackupErrorCode.recoveryFailed =>
      'Recovery verification failed. Keep your backup files and retry.',
  };

  Future<void> _resetLedger() async {
    if (busy) return;
    final s = widget.s;
    if (!await confirm(
          context,
          'Reset ledger?',
          'This removes all accounts, transactions and settings. Save a backup first.',
          'Continue',
        ) ||
        !mounted) {
      return;
    }
    if (s.hasLock && !await s.authenticate()) return;
    if (!mounted ||
        !await confirm(
          context,
          'Delete all local data?',
          'This cannot be undone.',
          'Delete everything',
        )) {
      return;
    }
    setState(() {
      busy = true;
      _setStatus(null);
    });
    try {
      await s.write((db) => db.reset());
      if (mounted) context.go('/onboarding');
    } catch (_) {
      _setStatus('Could not reset the ledger. Please retry.', error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final b = s.book;
    final hasLiveLedger = b != null && b.accounts.isNotEmpty && !s.failed;
    final last = DateTime.tryParse(
      b?.prefs['last_backup_at_utc'] ?? '',
    )?.toLocal();
    final calendar = CalendarFormatPreferences.fromPrefs(b?.prefs ?? {});

    return PopScope(
      canPop: !busy,
      child: PageBody('Data & Backup', [
        if (busy) const LinearProgressIndicator(),
        if (status != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(
                status!,
                style: statusIsError
                    ? TextStyle(color: context.colors.error)
                    : null,
              ),
            ),
          ),
        if (hasLiveLedger)
          Panel([
            Text('Back up', style: context.type.titleLarge),
            Text(
              last != null
                  ? 'Last backup · ${calendar.dateLabel(last)}'
                  : 'No backup yet',
            ),
            const Text(
              'Save an encrypted backup with at least 12 characters. Passphrases are never stored on this device and cannot be recovered.',
            ),
            TextField(
              controller: backupPassword,
              enabled: !busy,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Backup passphrase'),
            ),
            TextField(
              controller: backupConfirm,
              enabled: !busy,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Confirm passphrase',
              ),
            ),
            FilledButton(
              onPressed: busy ? null : () => _exportBackup('save'),
              child: const Text('Save encrypted backup'),
            ),
            OutlinedButton(
              onPressed: busy ? null : () => _exportBackup('share'),
              child: const Text('Share encrypted backup'),
            ),
          ]),
        Panel([
          Text('Restore', style: context.type.titleLarge),
          Text(
            hasLiveLedger
                ? 'Choose an encrypted .msb backup to preview. Your current ledger is backed up and verified to a separate file before replacement.'
                : s.failed
                    ? 'Your existing encrypted data is kept. Enter the backup passphrase to preview and recover your ledger.'
                    : 'Enter the original passphrase and choose an encrypted .msb backup to preview.',
          ),
          TextField(
            controller: restorePassword,
            enabled: !busy,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Restore passphrase'),
          ),
          OutlinedButton(
            onPressed: busy ? null : _restoreBackup,
            child: const Text('Choose backup'),
          ),
        ]),
        if (hasLiveLedger)
          Panel([
            Text(
              'Reset ledger',
              style: context.type.titleLarge?.copyWith(
                color: context.colors.error,
              ),
            ),
            const Text(
              'Danger zone. Removes all local accounts, transactions and settings. Save a backup first.',
            ),
            OutlinedButton(
              onPressed: busy ? null : _resetLedger,
              style: OutlinedButton.styleFrom(
                foregroundColor: context.colors.error,
                side: BorderSide(color: context.colors.error),
              ),
              child: const Text('Reset ledger'),
            ),
          ]),
      ]),
    );
  }
}

class _PreRestorePassphraseDialog extends StatefulWidget {
  const _PreRestorePassphraseDialog();

  @override
  State<_PreRestorePassphraseDialog> createState() =>
      _PreRestorePassphraseDialogState();
}

class _PreRestorePassphraseDialogState
    extends State<_PreRestorePassphraseDialog> {
  final first = TextEditingController();
  final second = TextEditingController();
  String? error;

  @override
  void dispose() {
    first.clear();
    second.clear();
    first.dispose();
    second.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Save current ledger first'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          const Text(
            'Before replacing your ledger, create an encrypted backup of your current data. Use at least 12 characters.',
          ),
          TextField(
            controller: first,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Pre-restore passphrase',
            ),
          ),
          TextField(
            controller: second,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Confirm pre-restore passphrase',
            ),
          ),
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(error!, style: TextStyle(color: context.colors.error)),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          final pass = first.text;
          if (pass.trim().length < 12 || pass != second.text) {
            setState(
              () => error = 'Use at least 12 characters and match both fields.',
            );
            return;
          }
          Navigator.pop(context, pass);
        },
        child: const Text('Save & verify backup'),
      ),
    ],
  );
}
