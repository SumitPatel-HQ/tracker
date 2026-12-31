# PROGRESS.md — Mindful Spend

Last updated: **2026-12-31** · Working name: **Mindful Spend** · Runtime: **Flutter + Dart (Android-first)**

> [!IMPORTANT]
> **Phase 5 · Synthetic Android preview.** Phase 1 setup built on Windows. Flutter 3.38.9, Dart 3.10.8, Gradle 8.14, JBR 21, Android SDK 37. Locked sqlite3 3.5.2 with sqlite3mc. Omitted optional drift_flutter because it pulled in EOL SQLite libraries.
>
> Astra integrated the offline UI, navigation, reports and local tools. Helium delivered setup, Drift, financial rules, encrypted database and recovery. OpenCode assignments targeted at Muse delivered formatters and split tests. Sol reviewed phases 3, 4 and 5. See the implementation report for findings and Astra follow-ups. The rebuilt APK passed static checks. Physical acceptance remains open.
>
> Integrated preview APK built and launched on the Android emulator. See [implementation report](IMPLEMENTATION_REPORT.md) for the feature checklist, Sol findings and acceptance limits.

Only the Medium Phone emulator was discovered. Synthetic use only until G-01 through G-06 pass on Galaxy A16. Use candidate dark colors for preview, bank and cash only, flat categories, no CSV or linked refunds. RULE-009 overrides rounded status bands in the design table. No product sign-offs inferred.

---

## 1. Research & Documentation Waves

| Wave | Thread / Owner | Model | Deliverable | Execution Status | Notes |
|---|---|---|---|---|---|
| Wave 1 | H1 · Cashew UI | Gemini Helium (`antigravity`) | [`docs/audit/01-cashew-ui.md`](audit/01-cashew-ui.md) | **Done** (static) | Commit `9cfbe50c16d95429891d44faf5f2c77a3abdb93b` |
| Wave 1 | H2 · Cashew Money | Gemini Helium (`antigravity`) | [`docs/audit/02-cashew-money.md`](audit/02-cashew-money.md) | **Done** (static) | Schema v46; confirmed no multi-category splits |
| Wave 1 | H3 · Actual Money | Gemini Helium (`antigravity`) | [`docs/audit/03-actual-money.md`](audit/03-actual-money.md) | **Done** (static) | Commit `4a53775f8c89a9fc1e77ea94d1a5467213394d4e` |
| Wave 1 | H4 · Flutter Charts | Gemini Helium (`antigravity`) | [`docs/audit/04-charts.md`](audit/04-charts.md) | **Done** (static) | `fl_chart 1.3.2` @ `709fe5789f859680098764fd124abe41b06b3673` |
| Wave 1 | H5 · User Design & Flows | Gemini Helium (`antigravity`) | [`docs/audit/05-screens.md`](audit/05-screens.md) | **Done** (static) | `deisgn_insop/DESIGN.md` + 6 `.png` files |
| Wave 1 | H6 · Platform & Security | Gemini Helium (`antigravity`) | [`docs/audit/06-platform.md`](audit/06-platform.md) | **Done** (static) | Workspace empty; `sqlite3mc` build hooks identified |
| Wave 2 | H7 · Reconciliation | Gemini Helium (`antigravity`) | [`docs/audit/07-reconciliation.md`](audit/07-reconciliation.md) | **Done** (paper-verified) | 16 contradictions resolved/logged |
| Wave 3 | Docs Owner (Phase A + B) | Gemini Helium (`antigravity`) | 18 docs + `DOCS_INDEX.md` | **Done** (authored) | Superseded by Wave 4 restructuring |
| Gate | Independent Review | GPT-6.2 Sol (`codex`) | Review findings + Wave 3 repair pass | **Done** (repaired) | All findings addressed |
| **Wave 4** | **MVP Scope Restructuring** | **Gemini Helium (`antigravity`)** | **19 indexed docs restructured (`19` V1.0 / `13` V1.5 / `8` V2.0+ / `4` Removed)** | **Done** (authored + verified) | Simplified schema (14→10 tables), Dark Theme promoted to V1.0, Splits kept mandatory; stale `docs/PROGRESS.md` removed |
| **Gate 2** | **Traceability & Scope Reviews** | **Muse Ember 1.1 Free + GPT-6.2 Sol** | Read-only audits + fix pass | **Done** (repaired) | Effort sums (`26.0–36.5 d`), `docs/audit/` links, restore swap recovery, split/budget boundaries fixed |

---

## 2. Open Product Decisions (Sumit Approval Needed)

| ID | Decision | Proposed Default | Impact / Blocks | Status |
|---|---|---|---|---|
| `OD-01` | Insights line chart stroke color | Sage `#4D6450` stroke (light) / `#8FA891` (dark) + Amber `#FFC255` peak marker | Visual identity (`SCR-006`) | **Open** |
| `OD-02` | Dark-mode hex token approval | Candidate ramp (`#141914`/`#1D241E`/`#242B24`/`#2E372F`) | **Blocks V1.0 `TKT-004` / `F-029`** | **Open** |
| `OD-03` | Default budget status threshold `T` | `80%` (`On Track` / `Nearing Limit` / `Over Budget`) | `F-014` (`SCR-005`) | **Open** |
| `OD-04` | V1.0 flat categories only (no tags/subcategories) | Flat custom categories + `Uncategorized` in V1.0 (`parent_id` & tags in V1.5) | `F-005`, `F-022` | **Open** |
| `OD-05` | `FLAG_SECURE` user toggle | Default ON; allow explicit opt-out toggle with privacy warning | `F-018` (`SCR-009`) | **Open** |
| `OD-06` | Bell icon destination | Hidden in V1.0 until alerts ship in V1.5 | `F-012` (`SCR-002`) | **Open** |
| `OD-07` | Proportional split algorithm (V1.5) | Hamilton largest-remainder with stable-order tie-breaking | `F-021` (V1.5) | **Open** |
| `OD-08` | External legacy data/code check | Confirm no repo/data outside `D:\LearningHub\Projects\AndroidIOS_Projects\expencetracker` | Stage 0 close | **Open** |
| `OD-09` | iOS roadmap & monetization | Android-only; no monetization (`F-044` recommended for removal) | Scope | **Open** |
| `OD-10` | **V1.0 simple refund handling** | Option A: record as `Income` with note; Option B: edit original purchase downward; Option C: pull minimal single-line refund into V1.0 | `F-009` deferral | **Open** |
| `OD-11` | **Manual `credit_card` account kind in V1.0** | Strictly `bank` & `cash` in V1.0 (or keep simple manual card balance + transfer repayment) | **Blocks `TKT-006`** (`F-004`, `F-010`, `DATABASE.md`) | **Open** |
| `OD-12` | **Read-only CSV export in V1.0** | Defer to V1.5 with CSV import (`F-026`) to drop `csv` dep from V1.0 (or keep optional export) | `F-019`, `TECH_STACK.md` | **Open** |

---

## 3. Implementation Ticket Checklist

Tickets are specified in [the implementation guide](IMPLEMENTATION_GUIDE.md). A checked item has focused implementation evidence. Unchecked items have outstanding verification or approval requirements even where code exists.

### Stage 0 · Inventory, SDK & Security Proof (`G-01`–`G-06`)
- [ ] `TKT-001` — Workspace inventory sign-off (`OD-08`) & Flutter Android scaffold (`no INTERNET`)
- [ ] `TKT-002` — Pruned V1.0 package resolution (`pubspec.yaml` + `pubspec.lock`) & license audit
- [ ] `TKT-003` — `sqlite3mc` build hook + `flutter_secure_storage` DEK prototype on Galaxy A16
- [ ] `TKT-003b` — Synthetic-data lock (`G-04`) + encrypted staging restore/rollback (`G-05`) on Galaxy A16
- [ ] `TKT-003c` — Merged release manifest & backup exclusion audit (`G-06`)
- [ ] `TKT-004` — Design token theme (light + dark, `F-029`, `OD-02`) + bundled Manrope & Hanken Grotesk fonts

### Stage 1 · Pure-Dart Ledger Engine & Simplified Encrypted Database (10 Tables)
- [x] `TKT-005` — Pure-Dart domain models & V1.0 rules (`RULE-001`–`005`, `007`–`009`, `011`–`012`)
- [ ] `TKT-006` — Simplified Drift schema (`v1`, 10 tables, 5 indexes), FK enforcement & migration harness
- [x] `TKT-007` — Atomic ledger use cases (opening, purchase, split, income, transfer, void + Undo, archive)
- [x] `TKT-008` — V1.0 domain & DB regression suite (`T01`–`T04`, `T06`, `E01`–`E02`, `E06`–`E09`, `E11`)

### Stage 2 · Daily-Use UI Shell, Entry Flows, Budgets & Charts
- [ ] `TKT-009` — Onboarding (`SCR-001`), Accounts/Categories UI (`SCR-010`) + One UI floating capsule & `+` (`F-006`)
- [x] `TKT-010` — Quick Add sheet (`SCR-003`) with inline keypad, account chip, recent categories & fixed Save
- [x] `TKT-011` — Mandatory Multi-category Split Receipt Editor (`SCR-004`)
- [x] `TKT-012` — History (`SCR-007`): grouping, search, basic filters, edit/split-edit, atomic void + Undo
- [x] `TKT-013` — Budget (`SCR-005`): clamped cycles, total cap, category caps, simple status bands (`T = 80%`)
- [x] `TKT-014` — Dashboard / Home (`SCR-002`): single-query hero (spend, budget remaining, owned balance), recent activity
- [ ] `TKT-015` — Insights (`SCR-006`): `fl_chart` `LineChart` & `PieChart` adapters, semantics, drill-down (`CH-01`–`CH-07`)

### Stage 3 · Beta Hardening, Privacy, Backup Recovery, Themes & Accessibility
- [ ] `TKT-016` — `local_auth` lock curtain (`SCR-012`), timeout, `FLAG_SECURE`, Android backup exclusion XML
- [ ] `TKT-017` — Versioned encrypted backup (`Argon2id` + `XChaCha20-Poly1305`), staged atomic restore & rollback (`T09`)
- [ ] `TKT-018` — Essential Settings (`SCR-009`, light/dark/system theme toggle, M3 sage switches) & Local Tools polish
- [ ] `TKT-019` — Accessibility, `320dp` layout, `2.0x` font scale, light + dark goldens & TalkBack audit (`T10`)
- [ ] `TKT-020` — Release-manifest no-network check, CI workflow & Galaxy A16 readiness verification

---

## 4. Test Execution Status

| Scope | Actual result |
|---|---|
| Toolchain and dependencies | Flutter doctor clean per Helium. Lockfile resolved. Use a space-free SDK path on Windows. Package license inventory in ../NOTICE.md, final review pending. |
| Static analysis | flutter analyze --no-pub passed with no issues |
| Host | flutter test --no-pub --concurrency=2 passed 63 tests. Includes exact paise, consistent snapshots, SQLite file encryption, restore failure paths, navigation, chart projections, split editing at 320dp/2x and an onboarding through Undo workflow |
| Android integration | flutter test --no-pub integration_test/vault_test.dart -d emulator-5554 passed 1 test before final review fixes. Secure storage, header, keyless rejection, keyed reopen and fresh-key restore on x86_64 |
| Android packaging | Debug integration APK and release variant built. Release APK signature verified, debug keystore. No INTERNET or ACCESS_NETWORK_STATE permission. allowBackup false and extraction XML present. sqlite3mc on arm64-v8a, armeabi-v7a and x86_64 |
| Release launch | Pre-review integrated APK installed on Medium Phone emulator. Accessibility tree showed onboarding. T3 device hub screenshot failed twice. No visual sign-off inferred |
| Pending | Physical Galaxy A16 G-01 through G-06, PIN/biometrics, actual process kill and rollback, timing, visual and TalkBack checks, release signing, hosted CI, final user decisions |

### S01 · Settings landing and preference access (`TKT-018`)

- Tools opens the grouped Settings landing with General, Appearance, Data & Backup, and About. The landing uses a neutral local-profile row until S02. See the [settings integration contract](../.scratch/settings-module/spec.md#settings-integration).
- `flutter analyze --no-pub` reported no issues. `flutter test --no-pub test/widgets/settings_test.dart` passed all five focused tests, including navigation at 320dp and 2× text in dark mode, reopening a saved theme, rejection of a preference write, and recovery from both first run and ledger-open failure.
- `flutter test --no-pub --concurrency=2` passed all 94 host tests, including the domain and lock suites. The standalone `dart test test/domain/` invocation stopped in the Windows native-assets hook because the SDK path contains a space.
- Offline Gradle `assembleDebug` succeeded for Android x64 with synthetic seeding enabled. The emulator returned `DEVICE_IN_USE` during installation because another session owned it. Installed Android navigation and control checks are pending.
- Galaxy A16 was unavailable. Physical verification for settings layout, app lock, backup, and real-data gates remains open.

### S07 · Transaction Entry Preferences (`TKT-018`)

- Added Transaction Entry settings page (`lib/features/transaction_entry_settings.dart`) with persisted preferences for default Expense/Income (`transaction_entry_default_kind`), Transfer shortcut visibility (`transaction_entry_transfer_shortcut`), and starting the More section expanded (`transaction_entry_expand_more`) for new Quick Add entries only.
- When the Transfer shortcut is hidden, Quick Add exposes Transfer through the discoverable `More transaction types` popup menu without discarding draft inputs. Existing transaction edits always initialize from their stored data with More collapsed and exact split validation preserved.
- In isolated S07 verification (`mindful-s07-verify-26b47c95`, using space-free SDK junction `D:/ms-flutter`):
  - `flutter test --no-pub test/widgets/transaction_entry_preferences_test.dart` passed all 3 tests (restart persistence + alternate Transfer path + shortcut off/on, edit/detail/split validation preservation, and 320dp / 2× dark-mode layout + rejected save rollback).
  - `flutter analyze --no-pub` reported no issues.
  - Note: in the isolated `HEAD` snapshot, `test/widgets/settings_test.dart` (`Tools opens grouped Settings and Back returns to Tools`) failed on `Data & Backup` being scrolled just below the 640px viewport because `HEAD`'s `_tap` helper lacks `ensureVisible` (already present in the working copy's pending Settings test edits). All 6 tests in `test/widgets/appearance_settings_test.dart` and the other 4 tests in `test/widgets/settings_test.dart` passed.
- Emulator was reserved by another session (`DEVICE_IN_USE`) and Galaxy A16 was unavailable; physical device verification remains open.

## 5. Implementation threads

| Phase | Assignment | Model and outcome |
|---|---|---|
| 1 | Environment & Project Setup | Helium, scaffold, version lock, Android configuration and initial APK |
| 2 | INR display utilities | OpenCode Muse target, exact Indian grouping and date tests |
| 2–4 | UI integration | Astra, themes, navigation, forms, main screens, projections and settings |
| 3 | Ledger and financial foundation | Helium, domain and Drift implementation |
| 3 | Phase 3 financial verification | Sol, critical mutable split and moderate transaction findings fixed by Astra, follow-up tests passed |
| 4 | Phase 4 integration verification | Sol, overflow, hidden values, chart period and grouped filters addressed by Astra |
| 5 | Encrypted database and recovery | Helium, vault, backup and restore. Astra wired secure storage on emulator |
| 5 | Focused split editor checks | OpenCode Muse target, five passing widget tests |
| 5 | Phase 5 final independent verification | Sol, synthetic preview only. Astra fixed the rename/key recovery window and missing-credential lockout, then ran 13 focused checks successfully. |

V1.5 and later work remains deferred. No recurring, linked refund, credit card, CSV, cloud, SMS, OCR, household or predictive features added.
