# TECH_STACK.md — Mindful Spend Technology Stack & Compatibility

- **Date:** 2026-12-31 (Pruned for Revised V1.0 Core MVP)
- **Decision Status:** **Single Flutter + Dart runtime selected** (Android-first). All package versions below are **candidate / unverified** until resolved into `pubspec.lock` during Stage 0 (`TKT-002`–`TKT-003`).

---

## 1. Runtime Selection & Superseded Expo Rationale

**Selected:** **Flutter + Dart** (single runtime, Windows 10/11 64-bit host → Android API 24–37).

**Why Expo / React Native is superseded:**
- Earlier notes explored React Native / Expo.
- Sumit selected **`fl_chart`** for spending trend and category ring visualizations, which is a pure Flutter package.
- Embedding a second UI runtime solely to render charts would double build pipelines, memory footprint, state synchronization, and testing complexity.
- **Explicitly excluded:** `expo`, `react-native`, `expo-router`, `expo-sqlite`, `react-native-reanimated`, and any WebView chart bridge.

---

## 2. V1.0 Candidate vs. Verified Compatibility Table

> [!WARNING]
> **Zero packages have been resolved together or compiled in this workspace yet.** Every row is marked **`CANDIDATE / UNVERIFIED`**. Do not treat declared constraints as a verified build until `pubspec.lock` is committed and Stage 0 Galaxy A16 gates pass.

| Layer | Package | Observed Candidate Version | Declared Constraints / Notes | License | Status |
|---|---|---|---|---|---|
| Runtime SDK | Flutter / Dart stable | Flutter `3.50.x` (e.g., `3.50.4`), Dart `3.14.x` | Android API `24–37` (AGP 8+); requires Git for Windows & Android SDK | BSD-3-Clause | **Candidate / Unverified** |
| State & DI | `flutter_riverpod` | `^3.5.0` | Reactive controllers, immutable provider scoping | MIT | **Candidate / Unverified** |
| Routing | `go_router` | `^18.2.1` | Shell routes for 4-tab capsule + sheets + drill-downs | BSD-3-Clause | **Candidate / Unverified** |
| Database ORM | `drift` | `2.35.4` | Type-safe SQLite, FKs, reactive streams, migrations | MIT | **Candidate / Unverified** |
| Drift Helper | `drift_flutter` | `0.3.0` | Optional helper; verify custom `NativeDatabase.createInBackground` setup for encryption | MIT | **Candidate / Unverified** |
| Codegen (dev) | `drift_dev`, `build_runner` | Match `drift 2.35.4` at Stage 0 | Dev-only; excluded from release APK | MIT / BSD-3 | **Candidate / Unverified** |
| Native SQLite + Encryption | `sqlite3` (v3.x hooks) + `sqlite3mc` | `sqlite3` v3.x with `source: sqlite3mc` | **Replaces EOL libs below.** Build hook compiles SQLite3MultipleCiphers | MIT (verify transitive) | **Candidate / Unverified (HIGH gate)** |
| Key Storage | `flutter_secure_storage` | Verify at Stage 0 (`pub.dev`) | Android KeyStore (`minSdk 23+`), stores 256-bit random DEK | BSD-3-Clause | **Candidate / Unverified** |
| Biometric / Device Lock | `local_auth` | Verify at Stage 0 (`pub.dev`) | `BiometricPrompt`, requires `FlutterFragmentActivity` + `USE_BIOMETRIC` | BSD-3-Clause | **Candidate / Unverified** |
| Charts | `fl_chart` | `1.3.2` (`709fe5789f859680098764fd124abe41b06b3673`) | Dart `>=3.6.2 <4.0.0`, Flutter `>=3.27.4`; deps: `equatable`, `vector_math` | MIT | **Candidate / Unverified** |
| Backup Crypto | `cryptography` (+ optional `cryptography_flutter`) | `^2.9.0` / `^2.3.4` | `Argon2id` KDF + `XChaCha20-Poly1305` (or `AES-256-GCM`) AEAD | Apache-2.0 | **Candidate / Unverified** |
| File Picker | `file_picker` | `^13.6.0` | SAF file picking for encrypted backup restore | MIT | **Candidate / Unverified** |
| Share Sheet | `share_plus` | Verify SDK-compatible at Stage 0 | Android `ACTION_SEND` export of encrypted backup (no storage permissions) | BSD-3-Clause | **Candidate / Unverified** |
| Formatting | `intl` | Verify SDK-compatible (`0.19.x`–`0.20.x`) | `en_IN` display formatting **only** (never arithmetic) | BSD-3-Clause | **Candidate / Unverified** |
| Testing | `flutter_test`, `integration_test` | Bundled with Flutter SDK | Unit, DB, widget, golden, on-device tests | BSD-3-Clause | **Candidate / Unverified** |

*(Also verify exact bundled licenses via `flutter pub deps` + `NOTICE` file during `TKT-002`.)*

---

## 3. Removed / Deferred Packages (Not in V1.0 `pubspec.yaml`)

These packages are **excluded from V1.0** because their features moved to V1.5:

| Package | Previously Included For | Why Deferred from V1.0 |
|---|---|---|
| `flutter_local_notifications` | Bill & daily reminder notifications (`F-020`) | Recurring bills (`F-015`/`F-038`) & advanced alerts deferred to V1.5. Also eliminates `POST_NOTIFICATIONS` permission in V1.0! |
| `timezone` | `zonedSchedule` reminders | Only needed once `flutter_local_notifications` ships in V1.5. |
| `flutter_timezone` | Local IANA timezone resolution for reminders | V1.0 uses local `YYYY-MM-DD` calendar dates (`DateTime.now()`). |
| `csv` | Read-only CSV export (`F-019`) / CSV import (`F-026`) | **Pending `OD-12`:** add only if CSV export is kept in V1.0; otherwise defer to V1.5 with `F-026`. |

---

## 4. Critical SQLite Packaging Note (EOL Packages)

Per [`audit/06-platform.md`](audit/06-platform.md) §2 & §4 and [`audit/07-reconciliation.md`](audit/07-reconciliation.md) C02:

- **`sqlite3_flutter_libs` (`0.6.0+eol`)** and **`sqlcipher_flutter_libs` (`0.7.0+eol`)** are **End-of-Life (EOL)** for `sqlite3` v3.x. **Do NOT add them to `pubspec.yaml`.**
- **Primary path:** Configure Dart build hooks in `pubspec.yaml`:
  ```yaml
  hooks:
    user_defines:
      sqlite3:
        source: sqlite3mc
  ```
- **Fallback (only if Windows→Android build hook fails in Stage 0):** Capture the exact compiler/hook error log, then evaluate temporarily pinning `sqlite3` v2.x with legacy cipher bindings. **Never** ship unencrypted SQLite while claiming encryption at rest.

---

## 5. `fl_chart 1.3.2` Hard Integration Notes

Pinned evidence: `imaNNeo/fl_chart` @ `709fe5789f859680098764fd124abe41b06b3673` ([`audit/04-charts.md`](audit/04-charts.md)).
- Pure Dart/Flutter rendering; zero native plugins or network permissions.
- Always pass explicit finite `minX`, `maxX`, `minY`, `maxY` with `15%` headroom (auto-bounds use `double.nan` with zero headroom). **Flat-series exception (`CH-02`):** for a constant positive series (e.g., `₹500`/day), pass explicit `[0, max(100, flat * 1.25)]` (`+25%` headroom above flat value).
- Pair `preventCurveOverShooting` with `isCurved: false` straight-segment fallback on sharp spikes.
- Explicitly set `fitInsideHorizontally: true`, `fitInsideVertically: true`, `maxContentWidth: 160–200` on tooltips.
- Enforce `value > 0` for `PieChartSectionData`.
- Wrap charts in explicit Flutter `Semantics` + accessible `>= 48dp` list rows.

---

## 6. Stage 0 Physical-Device Proof Gates (Galaxy A16)

Before entering Stage 1 real-data development or claiming encryption/recovery, **all 6 gates (`G-01`–`G-06`)** must pass on a physical **Samsung Galaxy A16** (Android):

| Gate | Proof Required | Pass Evidence |
|---|---|---|
| **G-01** | Clean `flutter pub get` + Android debug/release build on Windows host | Committed `pubspec.lock`, APK installs on A16 |
| **G-02** | `sqlite3mc` build hook compiles for `arm64-v8a` (and `armeabi-v7a` if targeted) | No native library load errors on launch |
| **G-03** | Encrypted DB three-part proof | (a) Raw `.sqlite` first 16 bytes != `"SQLite format 3\0"`, (b) keyless open fails with error, (c) keyed reopen reads exact synthetic fixture back |
| **G-04** | `local_auth` + `FlutterFragmentActivity` + `FLAG_SECURE` | Biometric/PIN prompt + device-credential fallback works; no-lock device safe; recent-app switcher hides screen |
| **G-05** | `Argon2id` benchmark + `T09` backup/restore prototype | Reasonable unlock time on A16; synthetic restore succeeds after fresh DEK reinstall; wrong-pass/corrupt/kill leaves live DB intact |
| **G-06** | Merged release manifest & backup exclusion check | Zero `android.permission.INTERNET` entry in release APK; `allowBackup="false"` and XML extraction rules verified |
