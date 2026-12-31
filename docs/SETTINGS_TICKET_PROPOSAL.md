# Mindful Spend settings — proposed implementation tickets

Approval draft. The configured issue tracker is local Markdown under `.scratch/<feature>/issues/`. After approval, publish one file per approved slice in dependency order with actual blocker references and the tracker’s status vocabulary. This draft uses the last upstream revision of [Matt Pocock’s /to-issues skill](https://github.com/mattpocock/skills/blob/f219e663795dd06357bfb1e1ce5b0afb4fd7d94f/skills/engineering/to-issues/SKILL.md).

## Repository and reference review

- The checkout contains an implemented Android-first Flutter preview. The older zero-code status in the project instructions differs from the implementation report. The physical Galaxy A16 gates still control real-data use. Build and test with synthetic fixtures until they pass. See [implementation report](IMPLEMENTATION_REPORT.md), [progress](PROGRESS.md) and [implementation guide](IMPLEMENTATION_GUIDE.md).
- Reviewed all six attached images: Settings landing, General/Appearance/Reminders and formatting notes, Transactions, Profile & Accounts, openGym Data & Backup, and Data/About navigation. The request mentions eight images. The repo also has an older settings design reference, whose visual details are subordinate to the design system.
- Reuse go_router, Riverpod’s existing Session, encrypted Drift `app_preferences`, and the existing PageBody, Panel, choices, pick, confirm and form components. Reuse the account/category tools, Quick Add, Activity/History, existing formatters and Vault. See [architecture](ARCHITECTURE.md), [design system](DESIGN_SYSTEM.md), [screen specs](SCREEN_SPECIFICATIONS.md), [database](DATABASE.md) and [financial rules](FINANCIAL_LOGIC.md).
- TKT-009 covers account/category management, TKT-010–012 cover entry/split/history, TKT-016 covers lock, TKT-017 covers backup, and TKT-018–020 cover settings, accessibility and release readiness. The two existing local Insights/Budget chart issues have separate scope. Formatting changes to their chart consumers still require an integration file handoff if chart edits are active.
- Cashew separates row presentation and account labels from input behavior and paid-state workflows. Its number-pad ordering is implemented on its custom keypad, and its attachment entry can add links to notes. Those behaviors informed the slice boundaries. Mindful Spend uses the system keypad, has its own split ledger model and currently has neither a payment scheduler nor attachment storage. [Cashew settings](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/settingsPage.dart) · [account labels](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/editWalletsPage.dart) · [transaction entry](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart) · [scheduled payment behavior](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/upcomingOverdueTransactionsPage.dart)

## Breakdown

| ID | Vertical slice | Blocked by | Existing feature or workflow |
|---|---|---|---|
| S01 | Settings landing, navigation and preference access | None | F-020, SCR-010 |
| S02 | Local profile and accounts | S01 | F-004, TKT-009 |
| S03 | General and category management, including INR | S01 | F-005, F-013, F-018, F-020, TKT-009/016 |
| S04 | Appearance | S01 | F-029, TKT-004/018 |
| S06 | Transaction List & Layout | S01 | F-011, TKT-012 |
| S07 | Transaction Entry Preferences | S01 | F-007/008/010, TKT-010/011 |
| S10 | Calendar Format | S01 | Quick Add, History, reports |
| S11 | Number Format | S01 | INR display, F-013/014/016/017 |
| S12 | Data & Backup | S01 | F-019, SCR-011, TKT-017 |
| S13 | About & Updates | S01. Live updates additionally need a confirmed distribution destination. | F-020, SCR-010 |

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
| Backup page, `lib/data/backup/`, `lib/platform/vault.dart` | S12 | Own recovery tests. Profile and feature tickets use portable preference keys and need no serializer changes. |
| Android activity and release version configuration | S13 through one integrated registration | S12 uses existing picker/share. Keep the release manifest policy and serialize any native glue changes. |
| `docs/PROGRESS.md`, package manifests and existing common test fixtures | Integrator | Merge each ticket’s verification result in sequence. |

**S01 handoff contract.** Define stable page IDs, entry routes/back behavior and the existing Session-based preference read/write contract. Each page owns its typed defaults and validation. Unset or invalid imported values use safe defaults. Write related values together through existing Drift operations, publish a changed value after successful persistence, and show the prior value and an error if saving fails. Keep feature keys in the encrypted preference store so the existing snapshot mechanism carries user preferences. Secrets, device grants and update configuration belong outside that store. Define shared date/number call-site conventions before parallel work and share existing widgets. No placeholder controls should ship.

**Verification baseline for every slice.** Use Sage/Material tokens and bundled type, English labels, representative light/dark checks and accessible navigation and control labels. Verify at 320dp and 2.0× text where the slice changes layout, use synthetic data and run `flutter analyze` plus the ticket’s focused coverage. Exercise restart by reopening the test DB or restarting the app. Record actual results in the existing progress log. Follow the project’s physical-device requirements for security, theme and layout. All currency state and calculations use integer paise and existing domain rules.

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

## Ticket drafts

### S01 — Settings landing, navigation and preference access

- **Objective.** Give users one place to find settings and preserve access to existing tools.
- **What to build.** A grouped Settings landing with an avatar/profile row, General, Appearance, Transactions, Set once, Data & Backup and About & Updates destinations as their pages become available. Ship the landing with working existing destinations.
- **Functional requirements.** Keep current Tools, direct `/data` recovery, onboarding and app-lock behavior. Publish the shared contracts listed above and use the existing Session/Drift preference path. Legacy preferences must carry forward.
- **UI/UX requirements.** Use wireframe grouping and existing page chrome. Use a neutral profile fallback until S02 supplies the local profile. Hide upcoming destinations until functional.
- **Acceptance criteria.** Existing Settings entry opens the landing. Working rows navigate and Back returns to the expected screen. A preference change through the existing Settings surface reloads correctly after restart, and a failed write reports an error without showing an unsaved value. Direct recovery still opens from first run and ledger-open failure.
- **Dependencies / Blocked by.** None.
- **Out of scope.** Individual settings features, preference schema replacement, global redesign.
- **Parallel execution readiness.** Land first and hand off the route, page, preference and presentation contracts. The integrator owns the route/index thereafter.

### S02 — Profile & Accounts

- **Objective.** Personalize the local profile and manage ledger accounts in one place.
- **What to build.** A page with editable name and bundled profile icon above existing account management.
- **Functional requirements.** Save the trimmed display name and icon ID together as portable preferences. Clearing the name restores the default label. Use a 40-character limit and reject or default unknown icon IDs safely. Profile changes update the Settings card. Reuse existing cash/bank account create/edit, default and archive workflows and preserve references and opening-balance rules.
- **UI/UX requirements.** Rounded profile card, labelled icon picker, separate Accounts group and existing form/save patterns. Show a sensible account empty state.
- **Acceptance criteria.** Name/icon survive restart and the landing reflects them. Cancel leaves preferences unchanged. Existing account edits, default selection and archive work from the new page and historical rows still resolve archived accounts.
- **Dependencies / Blocked by.** S01.
- **Out of scope.** Photo imports, login, cloud identity, extra account types and new accounting flows.
- **Parallel execution readiness.** Own the profile page, preference keys and tests. Reuse existing account form entry points. The integrator coordinates legacy Tools changes with S03.

### S03 — General & Category Management

- **Objective.** Put the existing ledger defaults and category controls where the wireframe locates General.
- **What to build.** A General page with read-only English, Edit categories, Budget cycle start, and a Privacy group. Provide the read-only INR currency row under Set once on the landing via the Settings registration contract.
- **Functional requirements.** Reuse flat expense/income category create, edit, reorder and archive. Use the existing cycle confirmation and atomic budget move. Retain hide amounts on launch, authenticated lock changes, timeout and screenshot/recents protection through existing paths.
- **UI/UX requirements.** Use labelled rows and status values for fixed English and Indian rupee. Keep the lock timeout conditional and cycle move confirmation explicit.
- **Acceptance criteria.** Category order, cycle day and privacy selections survive restart. An archived referenced category remains visible on historical data. Cancelled cycle confirmation or auth does not apply changes. Existing INR values and month-end behavior reconcile.
- **Dependencies / Blocked by.** S01.
- **Out of scope.** Translation, currency conversion, category hierarchy, new lock policy and reset.
- **Parallel execution readiness.** Own the General page and tests. The integrator wires the INR row and coordinates shared Tools entry points with S02.

### S04 — Appearance

- **Objective.** Let users change theme and density through a dedicated page.
- **What to build.** Move the existing theme and Compact layout controls into Appearance and verify their app-wide effects.
- **Functional requirements.** Keep the existing System, Light and Dark modes and current persisted keys. System follows Android, and the density control retains its current app-wide effect. Apply changes live and handle a save failure consistently.
- **UI/UX requirements.** Show selected mode and toggle state using existing components. Use the current Sage palette and map preview choices to real theme states.
- **Acceptance criteria.** Explicit Light/Dark, System following the device, and compact density work and survive restart. Verify both palettes and compact accessibility. OD-02 and TKT-004 govern release palette sign-off.
- **Dependencies / Blocked by.** S01. Product approval remains necessary for the release palette.
- **Out of scope.** Additional palettes, fonts, adaptive colors and density variants.
- **Parallel execution readiness.** Own Appearance and tests. Coordinate shared theme changes if the live bindings require edits.

### S06 — Transaction List & Layout

- **Objective.** Let users control how transactions appear and which row actions are visible in History.
- **What to build.** A layout page with synthetic previews of Standard and Detailed rows, an account-label switch, daily spend header visibility and optional visible row actions.
- **Functional requirements.** Apply persisted choices to History. Standard matches current behavior. Detailed shows the existing note when present and the split count if applicable. Default account and daily subtotal labels match current behavior. Visible actions expose the existing Edit/void flows while row tap still opens details. Daily totals use the current filtered spending projection, including matched allocations, and hidden amounts remain masked.
- **UI/UX requirements.** Provide compact real-component previews using synthetic rows. Keep actions reachable with labelled controls and preserve distinct matched/full receipt amounts.
- **Acceptance criteria.** Preferences survive restart and visibly affect History. A category-filtered split contributes only its matching allocation, transfers do not inflate spend, and edit/void/Undo behave correctly from both paths. Hiding a daily total or account label leaves the relevant information accessible in details.
- **Dependencies / Blocked by.** S01.
- **Out of scope.** Tags, pinning, gesture-only shortcuts, new accounting and changes to Home’s recent transactions layout.
- **Parallel execution readiness.** Own History/layout code and focused tests until the formatting handoff. Keep the History-only options scoped when using the shared Activity row.

### S07 — Transaction Entry Preferences

- **Objective.** Let users choose how new transaction entry opens.
- **What to build.** Preferences for default Expense/Income, Transfer shortcut visibility, and whether existing optional details start expanded. Reflect the wireframe’s entry preferences through supported features.
- **Functional requirements.** Use persisted defaults on ordinary new Quick Add entry only. Transfer remains reachable through an existing or dedicated explicit entry path when its shortcut is hidden. Explicit entry intents override defaults. Preserve mandatory editor inputs, split support, draft state, system keypad and validation. Existing stored transactions always initialize edits from their own data.
- **UI/UX requirements.** Name each behavior and include the current selection. Use the existing expandable More section and a discoverable Transfer action.
- **Acceptance criteria.** Each preference survives restart. Test new entry defaults and shortcut off/on, successful transfer through the alternate path, edit preservation and exact split validation.
- **Dependencies / Blocked by.** S01.
- **Out of scope.** Receipt attachments, generated titles, arbitrary prompt sequences, scheduled transactions, and custom keypad.
- **Parallel execution readiness.** Own the entry page, Quick Add integration and tests. Finish shared entry call-site edits before the formatting handoff.

### S10 — Calendar Format

- **Objective.** Make date presentation configurable while keeping ledger dates consistent.
- **What to build.** A Calendar Format page with date example, Date format, Date picker entry mode and First weekday.
- **Functional requirements.** Default to the current English short date (`2 Jan 2026`), offer ISO display (`2026-01-02`), calendar vs typed picker entry, and default/Monday/Sunday for app calendar grids. Apply date labels to existing History, Quick Add, reporting and backup previews. Use Flutter pickers and scoped calendar configuration that retains English; typed picker input follows its displayed hint. Date formatting does not affect the stored date, budget cycles, filters or exports.
- **UI/UX requirements.** Show an example using one known date per option. Verify both picker modes, accessible calendar headers and legible labels at narrow widths.
- **Acceptance criteria.** Settings reload after restart and affect date labels and picker behavior. Verify a month boundary and leap day and show that budgets and stored transaction dates are identical after changing preferences.
- **Dependencies / Blocked by.** S01.
- **Out of scope.** Scheduled calendar, time zone changes, and clock format/date-time controls until the app has a user-facing time-of-day consumer.
- **Parallel execution readiness.** Own page, date policy and isolated tests. Reserve existing consumer files after S06/S07/S12 and coordinate active chart edits.

### S11 — Number Format

- **Objective.** Let users choose how numbers are displayed without changing accounting.
- **What to build.** A page with INR grouping and percentage precision choices and previews. Preserve Indian grouping and the current percentage precision as defaults.
- **Functional requirements.** Offer Indian and international grouping for displayed INR amounts. Keep fixed two-decimal money display and existing input parsing. Offer 0, 1 or 2 places for percentage presentation wherever percentages are already displayed. Use exact input values and preserve existing thresholds, signs and hidden-amounts handling. Apply the setting to existing visible amount and percent presentation, including charts and previews.
- **UI/UX requirements.** Show `₹1,23,456.78` and `₹123,456.78` examples plus a representative percentage. Align numeric labels using the existing typography.
- **Acceptance criteria.** Choices survive restart. Verify zero, negatives, large values and hidden amounts. Changing grouping/precision leaves balances, split validation and budget band decisions identical.
- **Dependencies / Blocked by.** S01.
- **Out of scope.** Storage precision, alternate currencies, decimal input/parsing changes and OS keyboard layout.
- **Parallel execution readiness.** Own the page, number policy and isolated tests. Overlapping consumer files are handed off after S10.

### S12 — Data & Backup

- **Objective.** Make encrypted backup, restore and recovery understandable and safe on Android.
- **What to build.** Reorganize the existing Data page into Back up, Restore and a separate Reset ledger danger area. Extend the existing replace flow with an independently usable pre-restore MSB backup when a live ledger is present.
- **Functional requirements.** Reuse the existing versioned encrypted MSB snapshot and export/save/share UI plumbing. Cover accounts, events, postings, split allocations and memos, categories, budget cycles/caps and portable app preferences. File selection must enforce the current 64 MiB import ceiling against actual bytes even for unknown-length streams. Validate and stage before showing a privacy-aware replacement preview. Require explicit confirmation before replacing, and require a verified encrypted pre-restore backup saved to a separate user-selected document before any destructive swap. Use the current export passphrase rules and do not retain passphrases or device keys in preferences. Serialize writes across checkpoint and replacement or detect changed live state and restage before replacement. Abort safely if saving or verification fails, including a cancelled picker. Skip the pre-restore export on confirmed empty-ledger first run; if unreadable live data exists, preserve its encrypted recovery material and use a verified recovery path before permitting replacement. Keep Vault’s durable staging, swap, verification and rollback handling; retain the user’s pre-restore file after success. Keep the existing reset confirmation and lock flow.
- **UI/UX requirements.** Separate Save/Share, Choose backup/Preview, and Reset. Show current status and last successful backup, generic actionable failures and the replacement consequences. Honor hide-amounts in preview. Keep direct Data access from onboarding and recovery. No financial payloads, passphrases, paths or key material in release logs.
- **Acceptance criteria.** Round-trip a synthetic ledger with transfer, archived references, budget and split receipt allocations through a fresh install, including preferences, with exact balances. Restore over a live ledger produces a recoverable previous-ledger file. Wrong passphrase, tampered data, malformed relations, invalid split sums, oversize streams, picker cancellation, output failure and interrupted swap leave the previous ledger intact or recoverable without mixing rows. Verify repeat restore and failure recovery on a physical Galaxy A16 as part of existing gates.
- **Dependencies / Blocked by.** S01 and existing Vault/restore implementation. Real-data release depends on the existing physical gates, including TKT-017.
- **Out of scope.** Plain JSON exports, merge restore, receipt images/PDFs, ZIP, automatic backup, folder retention, CSV/PDF interchange, WebDAV and Android cloud backup.
- **Parallel execution readiness.** Own Data UI, Vault/backup changes and focused recovery tests. Preserve portable preference compatibility. Coordinate preview formatting through the handoff. Existing file picker/share dependencies suffice for the proposed scope.

### S13 — About & Updates

- **Objective.** Show the installed build and provide a user-initiated update check through its delivery channel.
- **What to build.** Exactly two page rows, **Current application version** and **Check for updates**.
- **Functional requirements.** Read installed Android package metadata dynamically through a narrow platform adapter; display version name and build code when available. The verified distribution today is a privately shared APK and the GitHub repository currently has no published releases. A private build without an approved destination reports that no update channel is configured. For a later APK build with an approved HTTPS release destination, hand off to Android’s browser on tap and let the distribution page show available releases. Do not guess from source metadata, scrape, poll or report a comparison the app did not perform. A Google Play build needs a confirmed listing and a Play listing handoff; a future native update flow is a separate release-channel decision. Handle launch failure in the existing action row or a message. Distribution config belongs to the build.
- **UI/UX requirements.** Version is read-only. Show only the two requested rows. Use a short unavailable status or message when needed. Move the existing license access to Local Tools if required by distribution notices.
- **Acceptance criteria.** Test version display with injected metadata and verify it on installed Android builds with differing version codes. Check app behavior with an approved destination, no configured channel, and a failed launch. The page contains exactly two rows. Verify the release manifest still omits Internet permission.
- **Dependencies / Blocked by.** S01. A live update destination is blocked pending distribution/channel confirmation; build-local version and truthful unavailable behavior are executable now.
- **Out of scope.** Tutorials, donations, changelog, network logs, support links, license controls on this page, background network, downloads and installation.
- **Parallel execution readiness.** Own the About page, platform adapter and its tests. Integrator serializes activity registration or Local Tools compatibility if necessary.

[Android package metadata](https://developer.android.com/reference/android/content/pm/PackageInfo) · [Android browser intents](https://developer.android.com/guide/components/intents-common#Browser) · [Play update channel](https://developer.android.com/guide/playcore/in-app-updates) · [Project release listing](https://github.com/SumitPatel-HQ/tracker/releases)

