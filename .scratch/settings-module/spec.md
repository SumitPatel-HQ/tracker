# Mindful Spend Settings

Approved implementation scope. The tracker numbers are sequential and each issue retains its original settings ID. The ticket breakdown follows [Matt Pocock’s /to-issues skill](https://github.com/mattpocock/skills/blob/f219e663795dd06357bfb1e1ce5b0afb4fd7d94f/skills/engineering/to-issues/SKILL.md).

## Repository and reference review

- The checkout contains an implemented Android-first Flutter preview. The older zero-code status in the project instructions differs from the implementation report. The physical Galaxy A16 gates still control real-data use. Build and test with synthetic fixtures until they pass. See [implementation report](../../docs/IMPLEMENTATION_REPORT.md), [progress](../../docs/PROGRESS.md) and [implementation guide](../../docs/IMPLEMENTATION_GUIDE.md).
- Reviewed all six attached images: Settings landing, General/Appearance/Reminders and formatting notes, Transactions, Profile & Accounts, openGym Data & Backup, and Data/About navigation. The request mentions eight images. The repo also has an older settings design reference, whose visual details are subordinate to the design system.
- Reuse go_router, Riverpod’s existing Session, encrypted Drift `app_preferences`, and the existing PageBody, Panel, choices, pick, confirm and form components. Reuse the account/category tools, Quick Add, Activity/History, existing formatters and Vault. See [architecture](../../docs/ARCHITECTURE.md), [design system](../../docs/DESIGN_SYSTEM.md), [screen specs](../../docs/SCREEN_SPECIFICATIONS.md), [database](../../docs/DATABASE.md) and [financial rules](../../docs/FINANCIAL_LOGIC.md).
- TKT-009 covers account/category management, TKT-010–012 cover entry/split/history, TKT-016 covers lock, TKT-017 covers backup, and TKT-018–020 cover settings, accessibility and release readiness. The two existing local Insights/Budget chart issues have separate scope. Formatting changes to their chart consumers still require an integration file handoff if chart edits are active.
- Cashew separates row presentation and account labels from input behavior and paid-state workflows. Its number-pad ordering is implemented on its custom keypad, and its attachment entry can add links to notes. Those behaviors informed the slice boundaries. Mindful Spend uses the system keypad, has its own split ledger model and currently has neither a payment scheduler nor attachment storage. [Cashew settings](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/settingsPage.dart) · [account labels](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/editWalletsPage.dart) · [transaction entry](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart) · [scheduled payment behavior](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/upcomingOverdueTransactionsPage.dart)

## Breakdown

| ID | Vertical slice | Blocked by | Existing feature or workflow |
|---|---|---|---|
| [S01](issues/01-settings-landing-and-preferences.md) | Settings landing, navigation and preference access | None | F-020, SCR-009, SCR-010 entry |
| [S02](issues/02-profile-and-accounts.md) | Local profile and accounts | S01 | F-004, TKT-009 |
| [S03](issues/03-general-and-category-management.md) | General and category management, including INR | S01 | F-005, F-013, F-018, F-020, TKT-009/016 |
| [S04](issues/04-appearance.md) | Appearance | S01 | F-029, TKT-004/018 |
| [S06](issues/05-transaction-list-and-layout.md) | Transaction List & Layout | S01 | F-011, TKT-012 |
| [S07](issues/06-transaction-entry-preferences.md) | Transaction Entry Preferences | S01 | F-007/008/010, TKT-010/011 |
| [S10](issues/07-calendar-format.md) | Calendar Format | S01 | Quick Add, History, reports |
| [S11](issues/08-number-format.md) | Number Format | S01 | INR display, F-013/014/016/017 |
| [S12](issues/09-data-and-backup.md) | Data & Backup | S01 | F-019, SCR-011, TKT-017 |
| [S13](issues/10-about-and-updates.md) | About & Updates | S01. Live updates additionally need a confirmed distribution destination. | F-020, SCR-010 |

S05 stays in the existing V1.5 reminder backlog. Retain the wireframe’s all-day or timed reminder and daily/weekly/monthly cadence as product input when notification scheduling is approved. S08 stays with post-V1.0 scheduled bills/templates planning. Auto-pay, paid-date policy, amount prompts, notifications and pinned items need a defined schedule or pinning model. S09 becomes the read-only INR row in S03. A selectable currency or exchange rates require the separate F-034 multi-currency scope.

## Dependency graph

```mermaid
flowchart LR
  S01["S01 Settings landing"]
  S01 --> S02["S02 Profile & Accounts"]
  S01 --> S03["S03 General & Categories"]
  S01 --> S04["S04 Appearance"]
  S01 --> S06["S06 Transaction List & Layout"]
  S01 --> S07["S07 Transaction Entry"]
  S01 --> S10["S10 Calendar Format"]
  S01 --> S11["S11 Number Format"]
  S01 --> S12["S12 Data & Backup"]
  S01 --> S13["S13 About & Updates"]
  Channel["Approved distribution destination"] -.->|Live update check| S13
  Gates["Galaxy A16 G-01–G-06"] -.->|Real-data release| Release["Release sign-off"]
```

## Parallel execution and file conflicts

1. **Foundation — S01.** Land the Settings route and define the page registration, preference and UI contracts. Give the integration owner sole write access to the central route/index, Settings landing and shared adapters. Keep existing routes available during migration.
2. **First parallel batch — S02, S03, S04, S06, S07, S12 and S13.** Each can use the same S01 commit in its own thread and worktree. S02 and S03 own separate settings page files and call the existing account/category entry points. The integration owner serializes any edits to the legacy Tools and app shell files. S12 owns vault and backup files. S13 owns its named Android bridge registration. Use a controlled integration handoff if more than one ticket needs the native activity.
3. **Formatting handoffs — S10 and S11.** Both can start their page, formatter policies and isolated tests after S01. Land consumer edits when S06, S07 and S12 finish editing their respective files. Land S10 consumer changes before S11 wherever both touch the same file. This order manages shared write access. S10 and S11 have no functional dependency on each other.
4. **Integration.** Register completed pages and update the existing progress log in merge order. Rebase on the integrated branch and run focused verification on each merge. Give each worker its own page and tests. The integrator alone changes shared test fixtures, progress, dependency manifests and shared routes, and coordinates with active visual or chart changes.

| File or area | Write owner | Consumers and conflict rule |
|---|---|---|
| `lib/features/settings.dart`, Settings index, router in `lib/app/spend.dart` | S01 then integrator | Reserve named destinations and preserve existing entry paths. Register completed pages via the integrator. |
| `lib/application/session.dart`, `lib/features/common.dart`, `lib/data/db/ledger_db.dart` | S01/integrator for shared changes | Page tickets use existing Session and Drift APIs. Preference keys are owned per page. No schema changes planned. |
| Legacy `lib/features/tools.dart` | Integrator | S02 and S03 reuse existing forms; dedicate any required extractions to one sequential handoff. |
| Theme wiring, `lib/theme/sage.dart` | S04 for theme-specific changes | Current theme bindings already exist. Coordinate any shared edits with the integrator and the active visual work. |
| `lib/features/activity.dart`, `lib/features/entry.dart` | S06 and S07 respectively, then formatting handoffs | S10/S11 update only formatting call sites after the owning worktree yields the file. |
| Formatter and chart/date consumers | S10 date, S11 number; integrator schedules overlapping files | Separate policy files. Sequential writes to any shared legacy formatter, History, Quick Add, Budget/Insights or backup preview files. |
| `lib/features/data_backup.dart`, `lib/data/backup/`, `lib/platform/vault.dart` | S12 | Own recovery tests. Profile and feature tickets use portable preference keys and need no serializer changes. |
| Android activity and release version configuration | S13 through one integrated registration | S12 uses existing picker/share. Keep the release manifest policy and serialize any native glue changes. |
| `docs/PROGRESS.md`, package manifests and existing common test fixtures | Integrator | Merge each ticket’s verification result in sequence. |

**S01 handoff contract.** Define stable page IDs, entry routes/back behavior and the existing Session-based preference read/write contract. Each page owns its typed defaults and validation. Unset or invalid imported values use safe defaults. Write related values together through existing Drift operations, publish a changed value after successful persistence, and show the prior value and an error if saving fails. Keep feature keys in the encrypted preference store so the existing snapshot mechanism carries user preferences. Secrets, device grants and update configuration belong outside that store. Define shared date/number call-site conventions before parallel work and share existing widgets. No placeholder controls should ship.

#### Settings integration

- The avatar opens Local tools (`/tools`), whose Settings row pushes `/settings`. Each installed Settings page is pushed by its `SettingsDestination.routeName`. Back from any row opened on the landing returns to Settings. Back from Settings returns to Local tools. Register new pages under the landing route and add their landing rows together. The reserved IDs live in [settings_routes.dart](../../lib/features/settings_routes.dart).
- General, Appearance and About use `/settings/general`, `/settings/appearance` and `/settings/about`. Data & Backup pushes the existing `/data` recovery route. Onboarding also opens `/data`. Ledger-open failure opens the same recovery page on its fallback navigator.
- Read the current preference snapshot from `session.book!.prefs` inside the existing Session listener. Decode and validate stored values at the consuming boundary. Use `Session.preference(key, value)` or `Session.preferences(values)` for an atomic group of related keys. Derive controls from saved state and use `message` for a failed save. When using a form control such as `pick` that keeps local selection, reset it to the saved value during confirmation or a pending write. Existing keys and values stay in the current store.
- Use `PageBody` and `Panel` for page chrome, with the existing `choices`, `pick`, `confirm` and form components for controls. Reuse `dayLabel` and the money formatters in [format.dart](../../lib/features/format.dart) at display call sites. Pass raw dates and integer paise to formatters, keep storage dates canonical, and use `Session.show` for amounts that respect the privacy mask. Future format preferences should share a policy across consumers.

### Shared verification
 Use Sage/Material tokens and bundled type, English labels, representative light/dark checks and accessible navigation and control labels. Verify at 320dp and 2.0× text where the slice changes layout, use synthetic data and run `flutter analyze` plus the ticket’s focused coverage. Exercise restart by reopening the test DB or restarting the app. Record actual results in the existing progress log. Follow the project’s physical-device requirements for security, theme and layout. All currency state and calculations use integer paise and existing domain rules.

### Completion gate for exposed settings

- After integration, open every approved destination from the normal Settings entry point on an installed Android build. Verify each visible control through its intended consumer. A preview, stored preference value, or isolated widget test alone does not establish that the behavior works.
- For every editable preference, verify the default, each supported choice, the effect on the real screen or flow, and the saved effect after a cold restart. On pages with a save or confirmation, verify that cancellation and failed writes preserve the previous saved state.
- For each action, verify the result and the applicable cancellation, unavailable, and failure states. For read-only rows, verify the displayed value comes from the correct source. Only expose destinations when their approved behavior is wired.
- About & Updates can start after S01. Product acceptance for a functional update check waits for an approved distribution destination and a successful handoff from an installed build. The private APK’s no-channel message covers unavailable behavior only.

## OpenGym source findings for S12

Source inspected at commit `1160bc003c7f568482331a089dcba18e6a472036`.

| Mechanism | openGym behavior and APIs | Mindful Spend scope |
|---|---|---|
| Manual JSON and restore | Serializes the live store. Mobile writes a cache file and uses Capacitor Filesystem/Share. Reads picked JSON/ZIP by content and prompts before replace or merge. Its sanitizer can drop malformed rows. [Export and import UI](https://github.com/DuarteSantos8/openGym/blob/1160bc003c7f568482331a089dcba18e6a472036/frontend/src/views/Settings.jsx#L378) · [Restore prompt](https://github.com/DuarteSantos8/openGym/blob/1160bc003c7f568482331a089dcba18e6a472036/frontend/src/components/backup-restore.js) · [Sanitizer](https://github.com/DuarteSantos8/openGym/blob/1160bc003c7f568482331a089dcba18e6a472036/frontend/src/lib/backup-sane.js) | Keep versioned JSON inside the existing authenticated encrypted MSB envelope. Stage and validate all ledger data. Reject invalid archives as a whole. |
| Change-triggered backup and retention | App/store changes can trigger a native save. One dated JSON per day goes into Documents/openGym by default. It keeps 14 matching copies, prunes after a successful write, and tries fallback filenames for scoped storage ownership conflicts. [Store triggers](https://github.com/DuarteSantos8/openGym/blob/1160bc003c7f568482331a089dcba18e6a472036/frontend/src/store/useStore.js) · [Mobile writer and retention](https://github.com/DuarteSantos8/openGym/blob/1160bc003c7f568482331a089dcba18e6a472036/frontend/src/lib/mobile.js#L390) | The write-before-prune pattern is compatible with future encrypted local rotation. Defer general automatic backups and retention pending a decision on portable unattended encryption and credential recovery. Apply the same write-before-replace principle to the one explicit pre-restore backup in S12. |
| Custom folder and Android permissions | The native Capacitor bridge uses Android’s Storage Access Framework tree picker and persists URI grants. The folder choice is device-local. Unusable grants can fall back with a status change. [Android bridge](https://github.com/DuarteSantos8/openGym/blob/1160bc003c7f568482331a089dcba18e6a472036/frontend/android/app/src/main/java/ch/duartesantos/opengym/BackupFolderPlugin.java) · [Android document picker](https://developer.android.com/guide/topics/providers/document-provider) | Use the existing file picker for per-operation user-selected documents and share for encrypted export. No broad storage permission. Defer persistent folder grants with automatic backups. |
| CSV export and import | Separate data-specific exports and in-tree CSV parser handle quoted fields, multiple header dialects and spreadsheet formula prefixes. [Export](https://github.com/DuarteSantos8/openGym/blob/1160bc003c7f568482331a089dcba18e6a472036/frontend/src/lib/export-csv.js) · [Import](https://github.com/DuarteSantos8/openGym/blob/1160bc003c7f568482331a089dcba18e6a472036/frontend/src/lib/import-csv.js) | CSV can support separate interchange later, with a ledger-specific schema and deduplication. Keep it outside S12 under OD-12/FR-029 and F-026. |
| ZIP with attachments | In-tree ZIP code stores JSON plus named, referenced media and validates media type, size and hash. Missing media can be reported. [Media handling](https://github.com/DuarteSantos8/openGym/blob/1160bc003c7f568482331a089dcba18e6a472036/frontend/src/lib/backup-media.js) · [ZIP code](https://github.com/DuarteSantos8/openGym/blob/1160bc003c7f568482331a089dcba18e6a472036/frontend/src/lib/zip.js) | Ledger receipt data and allocations already fit MSB. Receipt files need their own attachment model, privacy contract and versioned archive. Defer ZIP and file storage. |
| WebDAV | WebDAV client performs remote writes/listing/restore with account-scoped configuration and a secure-stored credential. The daily trigger runs when due while open or on resume. [Client](https://github.com/DuarteSantos8/openGym/blob/1160bc003c7f568482331a089dcba18e6a472036/frontend/src/lib/webdav.js) · [Runtime](https://github.com/DuarteSantos8/openGym/blob/1160bc003c7f568482331a089dcba18e6a472036/frontend/src/lib/webdav-run.js) | Exclude from the offline release. Users can explicitly share an encrypted manual backup through the system. |

The compatible implementation uses the existing Flutter `file_picker`, `share_plus`, Drift, Vault and native storage facilities. Do not port Capacitor, React, external accounts, media sync, CSV or ZIP dependencies for this ticket.
