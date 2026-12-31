# 13 · S12 Android SAF Read-Back Verification

Status: ready-for-agent

## Parent
[Mindful Spend Settings](../spec.md) (Follow-up from `/code-review` of `136c2fe..ded60a5`)

## Objective
Ensure `PlatformDataBackupAdapter.readSavedFile(uri)` reads back Android Storage Access Framework (`content://`) URIs via the native `ContentResolver` so pre-restore and unreadable-ledger recovery verify the **actual written document bytes**, instead of returning `null` and falling back to verifying in-memory `preBytes`.

## Scope (file ownership)
- `android/app/src/main/kotlin/com/mindfulspend/mindful_spend/MainActivity.kt`
- `lib/features/data_backup.dart`
- `test/widgets/data_backup_test.dart`

*Do not edit `lib/theme/sage.dart`, `lib/features/common.dart`, `lib/features/activity.dart`, `lib/features/settings.dart`, `lib/features/general_settings.dart`, `lib/features/transaction_list_settings.dart`, `lib/features/calendar_format_settings.dart`, `lib/features/transaction_entry_settings.dart`, `lib/features/format.dart`, `lib/features/category_management.dart`, `lib/features/account_management.dart`, or `lib/features/number_format_settings.dart` — those are owned by sibling tickets 11 and 12.*

## Tasks
1. **Native Android SAF read-back (`MainActivity.kt`):** On the existing platform channel (or a clean dedicated `MethodChannel` `com.mindfulspend.mindful_spend/backup_io`), implement a bounded `readDocument(uri, maxBytes)` method that:
   - Accepts only `content://` or `file://` URIs.
   - Opens via `contentResolver.openInputStream(uri)`.
   - Reads at most `maxBytes + 1` bytes and returns an explicit error if the document exceeds `maxBytes`.
   - Returns `ByteArray` on success, or explicit structured error on `SecurityException` / `FileNotFoundException` / `IOException`.
   - Never logs backup bytes or contents.
2. **Wire `PlatformDataBackupAdapter.readSavedFile(uri)` (`lib/features/data_backup.dart:77-84`):**
   - Keep `file://` reading directly via `File.fromUri(uri)`.
   - For `content://` URIs on Android, invoke the new `MethodChannel` method with `maxBackupImportBytes` ceiling.
   - In `_saveAndVerifyPreRestoreBackup` (`:226-233`) and `_saveAndVerifyUnreadableRecovery` (`:262-267`), **do not** silently fall back to verifying in-memory `preBytes` when `readSavedFile(uri)` returns `null` for an unreadable/failed document — treat read-back failure or byte mismatch as a verification error and abort the destructive swap.
3. **Tests (`test/widgets/data_backup_test.dart`):**
   - Test `PlatformDataBackupAdapter.readSavedFile` with a mock `MethodChannel` for `content://` URIs: matching bytes succeed, mismatched bytes fail, `PlatformException` / `null` fails verification and aborts destructive swap.

## Acceptance criteria
- `content://` URIs are read back through `ContentResolver.openInputStream` with bounded size enforcement (`maxBackupImportBytes`).
- No broad storage permissions or `INTERNET` permission are added to `AndroidManifest.xml`.
- Verification never silently treats a missing/failed read-back as verified using in-memory `preBytes`.
- Zero sensitive payload logging in Kotlin or Dart.
- `flutter analyze --no-pub` passes with zero issues.
- `test/widgets/data_backup_test.dart` passes (and verify Kotlin compiles cleanly if Android SDK/Gradle is available, or note clearly if skipped).

## Dependencies / Blocked by
- None (independent of tickets 11 and 12).
