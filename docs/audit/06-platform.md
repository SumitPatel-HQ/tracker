# H6 · Data Protection and Architecture Audit (`06-platform.md`)

**Thread:** H6 · Data protection and architecture  
**Status:** Static research & documentation complete (no app code built, no packages installed, no device tests executed)  
**Target:** Mindful Spend (working name) · Flutter Android-first · Local-only ledger  
**Date:** 30 December 2026  

---

## 1. Existing Workspace Inventory

Inspected `D:\LearningHub\Projects\AndroidIOS_Projects\expencetracker` (depth 2, including hidden entries).

| Path | Kind | Notes |
|---|---|---|
| `HELIUM_ORCHESTRATION.md` | File (8,791 B) | Research & documentation orchestration brief |
| `MINDFUL_SPEND_AUDIT.md` | File (23,891 B) | Comprehensive product and engineering audit |
| `deisgn_insop/DESIGN.md` | File (7,775 B) | Sage & Amber design token specification |
| `deisgn_insop/dashboard.png` | Image (64,683 B) | Dashboard reference screen |
| `deisgn_insop/history.png` | Image (67,601 B) | History reference screen |
| `deisgn_insop/screen.png` | Image (93,366 B) | Budget reference screen |
| `deisgn_insop/quick add.png` | Image (40,915 B) | Quick Add reference screen |
| `deisgn_insop/aetting.png` | Image (80,877 B) | Settings reference screen |
| `deisgn_insop/insight.png` | Image (109,035 B) | Insights reference screen |

**Explicit finding:** **No Flutter, Expo, or React Native application code exists in this workspace yet.** There is no `pubspec.yaml`, `package.json`, `android/`, `ios/`, `lib/`, existing SQLite database, or user transaction data to migrate. Consequently, this is a **greenfield single-Flutter project** with zero legacy migration risk inside this repo. (If any external repo or personal spreadsheet exists elsewhere, Sumit must confirm before Stage 0 closes.)

---

## 2. Candidate Stack & Compatibility Matrix

> **Evidence boundary:** Every version below is a **candidate version observed via official sources** (`pub.dev`, `docs.flutter.dev`, `drift.simonbinder.eu`, `developer.android.com`) as of review. **Zero packages have been resolved together, compiled, or verified in an app build** because no Flutter project exists yet. Final resolution must be locked in `pubspec.lock` during Stage 0.

| Layer | Candidate Package | Observed Version / Status | Official Source | Role & Compatibility Notes | Verified Build? |
|---|---|---|---|---|---|
| Runtime / SDK | Flutter / Dart stable | Flutter `3.50.x` (e.g., `3.50.4`), Dart `3.14.x` (e.g., `3.14.4`) | `docs.flutter.dev`, `flutterreleases.com` | Windows 10/11 (64-bit) host building Android API **24–37** (AGP 8+); requires Git for Windows and Android SDK/Studio. Visual Studio C++ workload is only needed for Windows desktop target, not Android-only builds. | **No** (not installed/verified in workspace) |
| State Management | `flutter_riverpod` | `^3.5.0` | `pub.dev/packages/flutter_riverpod` | Reactive state controllers, dependency injection, provider scoping for single-ledger queries. | **No** |
| Routing | `go_router` | `^18.2.1` | `pub.dev/packages/go_router` | Declarative routing for persistent shell capsule (Home, Budget, Insights, History) + Quick Add sheet + Settings/Tools + deep-link drill-downs from charts to filtered History. | **No** |
| Database / ORM | `drift` | `2.35.4` | `pub.dev/packages/drift` | Type-safe SQLite ORM, reactive streams, foreign keys, atomic transactions, schema migrations. | **No** |
| Drift Flutter Helper | `drift_flutter` | `0.3.0` | `pub.dev/packages/drift_flutter` | Convenience opener; verify whether encrypted `NativeDatabase.createInBackground` setup bypasses `drift_flutter` defaults. | **No** |
| Codegen (dev) | `drift_dev`, `build_runner` | Verify compatible pair at Stage 0 (`pub.dev`) | `pub.dev/packages/drift_dev`, `build_runner` | Dev-only table/query code generation. Never shipped in release APK. | **No** |
| SQLite Native & Encryption | `sqlite3` (v3.x hooks) + `sqlite3mc` | `sqlite3` v3.x with build hook `source: sqlite3mc` | `drift.simonbinder.eu`, `pub.dev/packages/sqlite3` | **CRITICAL UPDATE:** `sqlite3_flutter_libs` (`0.6.0+eol`) and `sqlcipher_flutter_libs` (`0.7.0+eol`) are **EOL/obsolete** for `sqlite3` v3.x. Use Dart/Flutter **build hooks** in `pubspec.yaml` to bundle **SQLite3MultipleCiphers (`sqlite3mc`)** instead. Must prove Windows-host Android NDK/hook build works on first prototype. | **No** (HIGH priority Stage 0 gate) |
| Key Storage | `flutter_secure_storage` | Verify exact minor at Stage 0 (`pub.dev`) | `pub.dev/packages/flutter_secure_storage` | Android KeyStore-backed storage (`minSdkVersion 23+`; aligns with Flutter's API 24 minimum). Stores the randomly generated DB master key wrapped by OS keystore. | **No** |
| Biometric / Device Lock | `local_auth` | Verify exact minor at Stage 0 (`pub.dev`) | `pub.dev/packages/local_auth` | Android `BiometricPrompt` (`minSdkVersion 23+`). Requires `USE_BIOMETRIC` permission and `MainActivity` extending `FlutterFragmentActivity` (not `FlutterActivity`). | **No** |
| Local Notifications | `flutter_local_notifications` | `^22.0.0` | `pub.dev/packages/flutter_local_notifications` | Scheduled bill/budget reminders via `zonedSchedule` with explicit `AndroidScheduleMode`. | **No** |
| Timezone DB | `timezone` | `^0.10.0` | `pub.dev/packages/timezone` | Required for `TZDateTime` local calendar scheduling. | **No** |
| Device Timezone Lookup | `flutter_timezone` | `^5.0.0` | `pub.dev/packages/flutter_timezone` | Reads device IANA timezone name for `tz.setLocalLocation`. | **No** |
| File Picker | `file_picker` | `^13.6.0` | `pub.dev/packages/file_picker` | SAF-based selection for importing encrypted backup files (and later CSV imports). | **No** |
| Share Sheet | `share_plus` | Verify exact version compatible with SDK (`pub.dev`) | `pub.dev/packages/share_plus` | Shares exported encrypted backup or CSV via Android `ACTION_SEND` without needing storage permissions. | **No** |
| CSV Export | `csv` | `^8.2.0` | `pub.dev/packages/csv` | Pure Dart CSV serialization for human-readable export (non-authoritative; cannot restore settings/links). | **No** |
| Backup Crypto (KDF + AEAD) | `cryptography` (+ optional `cryptography_flutter`) | `cryptography: ^2.9.0`, `cryptography_flutter: ^2.3.4` | `pub.dev/packages/cryptography` | Supports `Argon2id`, `Pbkdf2` (HMAC-SHA256), `AesGcm.with256bits()`, and `Xchacha20.poly1305Aead()`. Prefer `Argon2id` + `XChaCha20-Poly1305` (or `AES-256-GCM`) for portable encrypted backups. Benchmark Argon2id memory/time on Galaxy A16. | **No** |
| Formatting / l10n | `intl` | Verify SDK-compatible version (`pub.dev`, e.g., `0.19.x`–`0.20.x`) | `pub.dev/packages/intl` | INR formatting (`en_IN` lakh/crore grouping) and localized date formatting for UI display only. **Never** use `intl` parsing/doubles for ledger arithmetic. | **No** |
| Charts | `fl_chart` | `1.3.2` (from `MINDFUL_SPEND_AUDIT.md`, F1: Dart `>=3.6.2 <4.0.0`, Flutter `>=3.27.4`) | `pub.dev/packages/fl_chart` | Owned in detail by H4 (`04-charts.md`). Listed here only for SDK compatibility tracking. | **No** |
| Testing | `flutter_test`, `integration_test` | Bundled with Flutter SDK | `docs.flutter.dev` | Unit, widget, golden, and on-device integration tests. | **No** |

### Superseded Technologies
Per `MINDFUL_SPEND_AUDIT.md` §1, choosing `fl_chart` makes this a **single Flutter/Dart runtime**. Expo, React Native, Expo Router, Expo SQLite, and Reanimated are superseded and must not be introduced.

---

## 3. Architecture & Dependency Direction

Keep all financial arithmetic and invariants in **pure Dart** with zero Flutter, Drift, or platform-plugin imports so domain tests run fast without an emulator.

```mermaid
flowchart TD
    UI["Flutter Views & fl_chart Adapters<br/>(Screens, Sheets, Widgets)"]
    State["Riverpod Controllers / Notifiers<br/>(UI State, Drafts, Lock Gate)"]
    UC["Use Cases<br/>(RecordReceipt, EditSplit, RecordRefund, CreateBackup, RestoreBackup)"]
    Domain["Pure Dart Ledger Rules<br/>(Minor units, Split reconciliation, Allowance, Cycle math)"]
    Ports["Repository & Service Interfaces<br/>(LedgerRepo, SecureKeyStore, AuthGate, Notifier, BackupCrypto)"]
    DriftImpl["Drift + sqlite3mc Adapter<br/>(Atomic transactions, FK enforcement, Migrations)"]
    PlatImpl["Platform Service Adapters<br/>(flutter_secure_storage, local_auth, notifications, file_picker, share_plus, cryptography)"]

    UI --> State
    State --> UC
    UC --> Domain
    UC --> Ports
    DriftImpl -.->|implements| Ports
    PlatImpl -.->|implements| Ports
```

### Architectural Rules
1. **Single source of truth:** Account balances, net spending, category remaining, and daily allowance are derived from posted `Event` / `Posting` / `Allocation` rows inside Drift queries. Never cache a mutable balance column updated separately in UI state.
2. **Database encryption boundary:** `NativeDatabase.createInBackground` runs a `setup: (rawDb)` callback **before** Drift opens tables, executes `PRAGMA key = '...'` (using raw hex/escaped key from `SecureKeyStore`), and enables `PRAGMA foreign_keys = ON;`.
3. **No business math in widgets or chart builders:** Formatters convert integer minor units (`int` paise) to display strings at the presentation edge only.
4. **No sensitive logs:** Strip or avoid logging amounts, merchant names, notes, keys, passphrases, or backup contents in release builds (`kReleaseMode`).

---

## 4. Database Encryption & Key Management Strategy

### 4.1 SQLite Encryption via `sqlite3mc` Build Hooks
Because `sqlcipher_flutter_libs` is now `0.7.0+eol`, the recommended path for Drift + `sqlite3` v3.x is **SQLite3MultipleCiphers (`sqlite3mc`)** configured via Dart build hooks in `pubspec.yaml`:

```yaml
hooks:
  user_defines:
    sqlite3:
      source: sqlite3mc
```

**Risks & constraints to verify in Stage 0:**
- **Build-hook maturity on Windows host targeting Android:** Confirm `sqlite3` v3.x hook downloads/compiles the correct Android ABIs (`arm64-v8a`, `armeabi-v7a`, `x86_64`) cleanly on Windows 10/11 without requiring fragile local CMake/NDK overrides.
- **Cipher verification:** Do not assume `PRAGMA key` succeeded silently. Run a smoke test in the Stage 0 prototype that opens the raw `.sqlite` file **without** a key (or inspects its first 16 bytes) to prove it does **not** begin with the plaintext SQLite header `"SQLite format 3\0"`.
- **Fallback plan if hooks fail in Stage 0:** Document exact error output before considering pinning an older `sqlite3` v2.x + `sqlcipher_flutter_libs` EOL line or a platform-level alternative. Do **not** silently ship an unencrypted SQLite file while claiming encryption.
- **Licensing check:** Record `sqlite3mc` (MIT/permissive) and transitive native library licenses in `TECH_STACK.md` during Wave 3.

### 4.2 Key Storage (`flutter_secure_storage`)
- Generate a cryptographically random 32-byte (256-bit) **Database Encryption Key (DEK)** on first setup using `Random.secure()` (or `cryptography`).
- Store the hex/base64-encoded DEK in `flutter_secure_storage` backed by Android KeyStore.
- **Never** hardcode keys, derive the DB key solely from a weak 4-digit PIN, or write the DEK into SharedPreferences, Drift settings tables, or logs.
- **Important distinction:** `local_auth` (biometric/PIN gate) only blocks the UI layer when the app opens or resumes; it **does not encrypt the SQLite file on disk by itself**. True encryption at rest requires `sqlite3mc` + Android KeyStore-protected DEK.

### 4.3 Lock Screen & Fallback Behaviour (`local_auth`)
- Require `MainActivity extends FlutterFragmentActivity` and `<uses-permission android:name="android.permission.USE_BIOMETRIC"/>`.
- Support configurable lock timeout (e.g., immediately, 1 min, 5 min, 15 min on backgrounding) triggered via `WidgetsBindingObserver` lifecycle hooks.
- **Fallback matrix:**
  1. **Biometric available & enrolled:** Present `BiometricPrompt` with device credential fallback (`biometricOnly: false` so PIN/pattern/password works if biometrics fail).
  2. **Biometric temporarily locked out / failed:** Degrade cleanly to Android device credential (PIN/pattern/password).
  3. **No device lock enrolled (`isDeviceSupported() == false`):** Do not brick access to the user's ledger. Allow opt-in/disable lock with a clear privacy warning that anyone with physical access to the unlocked phone can open the app.
  4. **App unlock while database is locked:** Hold the UI behind an opaque lock curtain (never flash dashboard amounts before auth completes). If using `FLAG_SECURE`, recent-app thumbnails stay blanked even during backgrounding.

---

## 5. Android Data Protection & Privacy Controls

### 5.1 Android Auto Backup & Device-to-Device (D2D) Transfer
By default on Android, app data can be backed up to Google Drive and copied via D2D transfer. Because our DEK lives in Android KeyStore (which **does not** reliably transfer across devices/reinstalls), allowing Android to blindly restore an encrypted `.sqlite` file without its matching key would leave an **unreadable orphaned database**.

**Required configuration:**
1. Set `android:allowBackup="false"` in `android/app/src/main/AndroidManifest.xml` (blocks cloud backup).
2. Add `android:dataExtractionRules="@xml/data_extraction_rules"` (Android 12+ / API 31+) to explicitly exclude both `<cloud-backup>` and `<device-transfer>` domains for the database directory, WAL/SHM files, temporary staging files, and preferences.
3. Also provide `android:fullBackupContent="@xml/backup_rules"` for API 24–30 consistency.
4. Direct users to Mindful Spend's **own versioned encrypted backup** for intentional device migration and reinstall recovery.

### 5.2 Recent-App Snapshots & Screen Capture (`FLAG_SECURE`)
- Apply `WindowManager.LayoutParams.FLAG_SECURE` to `MainActivity` window (either always-on by default or as an enabled-by-default privacy toggle with clear explanation).
- **Effect:** Blocks screenshots, screen recordings, recent-app task switcher previews, and Android system Content Capture of financial figures.
- **Developer note:** While debugging screenshots/goldens, test `FLAG_SECURE` explicitly on a physical device; confirm that toggling it off (if user opts in for support screenshots) only affects the active session/setting explicitly chosen.

### 5.3 Notification Privacy Previews
- On Android, lock-screen notifications can expose merchant names and INR amounts.
- Set default Android notification channel/builder visibility to **`NotificationVisibility.private`** (shows generic message on lock screen, e.g., *"Mindful Spend reminder"* while hiding bill title/amount until unlocked).
- Offer an explicit user preference to allow detailed previews if desired, defaulting to **private**.

### 5.4 No-Network Verification
Flutter's project template places `<uses-permission android:name="android.permission.INTERNET"/>` in **`android/app/src/debug/AndroidManifest.xml`** (for Hot Reload / DevTools), **not** in `android/app/src/main/AndroidManifest.xml`.

**Required privacy posture & verification:**
1. **Do NOT add `INTERNET` permission** to `android/app/src/main/AndroidManifest.xml` or `profile/AndroidManifest.xml`.
2. **Verify merged release manifest** during CI/build (`build/app/intermediates/merged_manifest/release/AndroidManifest.xml` or `apkanalyzer manifest permissions app-release.apk`) to confirm **zero** transitive plugin injected `INTERNET` or `ACCESS_NETWORK_STATE`.
3. **Runtime check:** Do not claim *"zero outbound network traffic"* publicly until a release APK is inspected via merged manifest **and** tested on a physical device (no network sockets opened, offline airplane-mode full workflow passes).
4. Note: Any future opt-in crash reporting, sync, or currency rate fetching would violate this posture and requires an explicit product/privacy review.

---

## 6. Notifications & Android 13/14+ Permission Rules

| Permission / Mechanism | Android Version | Behaviour & Risk | Required Handling |
|---|---|---|---|
| `POST_NOTIFICATIONS` | Android 13+ (API 33+) | Runtime permission denied by default until user approves. | App must work 100% if denied. Keep upcoming/overdue bills visible in-app on Dashboard & Schedules. Show non-nagging status inside Reminders settings with an action to open system settings if permanently denied. |
| `SCHEDULE_EXACT_ALARM` | Android 12+ (API 31+), restricted on Android 14+ (API 34+) | Denied by default for non-exempt newly installed apps on Android 14+. Google Play restricts `USE_EXACT_ALARM` to alarm/calendar apps. | **Default to `AndroidScheduleMode.inexactAllowWhileIdle`** (battery-friendly, no special exact-alarm prompt required). Offer exact alarms only if user explicitly opts in and grants `SCHEDULE_EXACT_ALARM` in system settings. |
| `RECEIVE_BOOT_COMPLETED` | All APIs | Alarms are cleared on device reboot. | Reschedule pending bill/budget reminders on boot and on app startup. |
| Timezone changes / DST / travel | All APIs | `tz.local` can drift after user changes timezone. | Re-read device timezone via `flutter_timezone` on app resume; reschedule future occurrences using local calendar date + preferred reminder time. |
| Duplicate prevention | All APIs | Repeated edits or reschedules can double-fire reminders. | Use deterministic notification IDs derived from `schedule_occurrence.id` (never random IDs). Cancel old notification when an occurrence is paid, skipped, deleted, or rescheduled. |

---

## 7. Encrypted Backup, Restore & CSV Export Architecture

### 7.1 Portable Encrypted Backup Format (Authoritative Recovery)
Because the on-device DEK is bound to Android KeyStore, backups **must** use an **independent user-chosen recovery passphrase** (never the local device KeyStore key).

Proposed versioned container (e.g., `.msbackup`, JSON envelope or binary header + AEAD payload):
- `format_version` (integer, e.g., `1`)
- `app_schema_version` (integer matching Drift `schemaVersion`)
- `kdf` (`algorithm: "argon2id"`, `memory_kib`, `iterations`, `parallelism`, `salt` — random 16 bytes; or `pbkdf2-hmac-sha256` fallback if Argon2id benchmark is too slow on low-end ARM devices)
- `cipher` (`"xchacha20-poly1305"` or `"aes-256-gcm"`, random `nonce`, authentication `tag`)
- `created_at_utc` (ISO-8601 UTC timestamp)
- `payload`: encrypted snapshot containing a consistent SQLite database export (`VACUUM INTO`) or canonical versioned JSON dump of all ledger entities (accounts, events, postings, allocations, categories, budgets, schedules, preferences — **excluding** local KeyStore secrets).

**Rule:** Use `package:cryptography` directly. **Zero home-grown cryptography.** Do not store the backup passphrase in the app database.

### 7.2 Encrypted Staging Restore with Atomic Rollback (`T09` Guarantee)
Never decrypt or overwrite the live database file in place.

```mermaid
sequenceDiagram
    participant U as User
    participant A as App / RestoreUseCase
    participant S as Staging File (.staging.sqlite)
    participant L as Live DB (.sqlite)
    participant B as Rollback Copy (.rollback.sqlite)

    U->>A: Select backup file + enter passphrase
    A->>A: Parse header, verify format_version
    A->>A: Derive key (Argon2id/PBKDF2) + AEAD decrypt
    alt Wrong passphrase or corrupted file/MAC
        A-->>U: Fail safely (live DB untouched)
    else Decrypted OK
        A->>S: Write plaintext/re-keyed DB into isolated staging file
        A->>S: Verify PRAGMA integrity_check, foreign_key_check, schema version, event/posting/allocation sums & balances
        alt Validation fails
            A->>S: Delete staging file
            A-->>U: Report exact validation error (live DB untouched)
        else Validation passes
            A-->>U: Show preview (date range, accounts, tx count, net total)
            U->>A: Confirm replace
            A->>L: Close Drift connection cleanly (checkpoint WAL)
            A->>B: Move/copy current live DB to rollback path
            A->>S: Atomically rename/replace staging DB into live path (re-keyed with local DEK)
            A->>L: Reopen Drift + verify quick read
            alt Reopen fails or interrupted
                A->>B: Restore rollback copy back to live path on next boot
                A-->>U: Recovery message (prior ledger preserved)
            else Success
                A->>B: Delete rollback copy
                A-->>U: Restore complete
            end
        end
    end
```

**Startup crash recovery:** On app launch, if a `.rollback.sqlite` exists without a valid completed restore marker, automatically verify the live DB; if missing/corrupt, swap `.rollback.sqlite` back before mounting the UI.

### 7.3 CSV Export (Non-Authoritative Readable Copy)
- Exported via `package:csv` + `share_plus` (no broad storage permission needed).
- Warn user explicitly before exporting: *"CSV files are **unencrypted** plaintext and **cannot** restore settings, budgets, or linked split/refund IDs."*
- Neutralize formula injection (`=`, `+`, `-`, `@` leading characters in merchant/note fields) if users open CSV in Excel/Sheets.

---

## 8. Smallest Physical-Device Proof Required Before Real User Data

Before Sumit or any beta tester enters real transactions, execute this **minimum Stage 0 proof** on a real Android device (target: **Samsung Galaxy A16**):

1. **SDK & Build Hook Proof (Windows → Android):** Create a minimal Flutter prototype using `drift` + `sqlite3` (v3.x hook `source: sqlite3mc`), build a **release APK** on Windows, install on Galaxy A16, confirm app launches with zero missing native `.so` errors.
2. **Encryption-at-Rest Proof:** Create a test row (`₹2,450` marker). Pull or inspect the `.sqlite` file in app storage (debug/run-as in debuggable test build) and confirm:
   - First 16 bytes are **not** `"SQLite format 3\0"`.
   - Opening the file without the `PRAGMA key` fails cleanly.
   - Reopening with the `flutter_secure_storage` DEK reads the exact marker row.
3. **Biometric / Lock Fallback Proof:** Test `FlutterFragmentActivity` + `local_auth` with fingerprint enrolled, failed/cancelled biometric falling back to device PIN, and backgrounding/resuming with `FLAG_SECURE` showing a blank recents thumbnail.
4. **No-Network Release Manifest Proof:** Run `apkanalyzer manifest permissions app-release.apk` (or inspect merged manifest) and verify **`android.permission.INTERNET` is absent**.
5. **Backup / Restore / Rollback Proof (`T09`):** Export an encrypted backup with passphrase A, uninstall & reinstall the app (simulating lost KeyStore key / new phone), verify:
   - Wrong passphrase fails without crashing or altering empty ledger.
   - Corrupted byte in backup fails AEAD check.
   - Valid passphrase restores the exact fixture into staging, previews counts/totals, and swaps atomically.
   - Simulated interrupted swap preserves prior ledger via rollback.
6. **Notification Permission Denial Proof:** Deny `POST_NOTIFICATIONS` on Android 13+; confirm app stays fully usable with no crash, shows in-app bill status, and uses `inexactAllowWhileIdle` without requesting `SCHEDULE_EXACT_ALARM`.

---

## 9. Sources Used

- Flutter docs (stable SDK, Windows host, Android API levels 24–37, `INTERNET` manifest separation): `https://docs.flutter.dev`
- Drift encryption & `sqlite3mc` build hooks: `https://drift.simonbinder.eu` (encryption guide)
- Package registries (`pub.dev`):
  - `flutter_riverpod` (`^3.5.0`), `go_router` (`^18.2.1`)
  - `drift` (`2.35.4`), `drift_flutter` (`0.3.0`), `drift_dev`, `build_runner`
  - `sqlite3`, `sqlite3_flutter_libs` (`0.6.0+eol`), `sqlcipher_flutter_libs` (`0.7.0+eol`)
  - `flutter_secure_storage`, `local_auth`
  - `flutter_local_notifications` (`^22.0.0`), `timezone` (`^0.10.0`), `flutter_timezone` (`^5.0.0`)
  - `file_picker` (`^13.6.0`), `share_plus`, `csv` (`^8.2.0`)
  - `cryptography` (`^2.9.0`), `cryptography_flutter` (`^2.3.4`)
  - `intl`, `fl_chart` (`1.3.2` per `MINDFUL_SPEND_AUDIT.md`)
- Android developer docs (`allowBackup`, `dataExtractionRules`, `FLAG_SECURE`, `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`): `https://developer.android.com`
- Project inputs: `HELIUM_ORCHESTRATION.md`, `MINDFUL_SPEND_AUDIT.md`, workspace directory inspection.

---

## 10. Unresolved Questions & Decisions Needed

1. **External legacy data:** Confirm no older Mindful Spend repo or spreadsheet exists outside this workspace.
2. **Android-only vs future iOS:** Affects whether `sqlite3mc` hook testing must also cover iOS/macOS later (iOS build requires macOS).
3. **`sqlite3mc` Windows-to-Android build hook:** Must be empirically proven in Stage 0; if unstable, decide whether to pin an older `sqlite3` v2.x line temporarily or wait for hook fix.
4. **Argon2id performance on Galaxy A16:** Benchmark target KDF parameters (`memory_kib`, `iterations`, `parallelism`) so backup/restore stays responsive (~0.5–1.5s) without starving RAM.
5. **Exact vs inexact reminders:** Confirm whether bill reminders are acceptable as `inexactAllowWhileIdle` (recommended) to avoid Google Play `SCHEDULE_EXACT_ALARM` friction.
6. **`FLAG_SECURE` default:** Confirm always-on vs user-toggleable (default ON recommended for financial privacy).
7. **Exact lock-step package versions:** Resolve `flutter_secure_storage`, `local_auth`, `share_plus`, `intl`, `drift_dev`, and `build_runner` together with Flutter stable and commit `pubspec.lock` in Stage 0.

---

## 11. Suggested Acceptance Criteria (for Wave 2/3 & Stage 0)

- **AC-PLAT-01:** `TECH_STACK.md` explicitly lists `sqlite3_flutter_libs` and `sqlcipher_flutter_libs` as EOL and specifies `sqlite3` v3.x build hooks (`source: sqlite3mc`), with candidate vs verified versions clearly separated.
- **AC-PLAT-02:** `SRD.md` and `ARCHITECTURE.md` mandate pure-Dart financial logic with zero Flutter/Drift imports and single source of truth via derived Drift queries.
- **AC-PLAT-03:** `android/app/src/main/AndroidManifest.xml` omits `INTERNET` permission, sets `allowBackup="false"`, configures `dataExtractionRules` to exclude cloud and D2D backups, and enables `FLAG_SECURE` and `NotificationVisibility.private` by default.
- **AC-PLAT-04:** Stage 0 prototype completes all six Galaxy A16 proofs in §8 before any real user financial data is entered.
- **AC-PLAT-05:** Restore flow implements staging decryption, integrity/balance validation, preview, atomic swap, and crash-safe rollback (`T09`).
- **AC-PLAT-06:** CSV export explicitly warns that it is unencrypted and non-authoritative, and escapes formula-injection prefixes.
