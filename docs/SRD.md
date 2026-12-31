# SRD.md — Mindful Spend Software Requirements Document

- **Version:** 2.0 (Revised V1.0 Core MVP Scope)
- **Date:** 2026-12-31
- **Traceability:** Links Feature IDs (`F-xxx` in [`PRD.md`](PRD.md)) → Rules (`RULE-xxx` in [`FINANCIAL_LOGIC.md`](FINANCIAL_LOGIC.md)) → Screens (`SCR-xxx` in [`SCREEN_SPECIFICATIONS.md`](SCREEN_SPECIFICATIONS.md)) → Tests (`TESTING.md`).

---

## 1. Functional Requirements — V1.0 Core MVP (`FR-xxx`)

*(IDs for deferred V1.5 requirements are preserved in §2 so requirement traceability never breaks.)*

| ID | Requirement | Feature | Rule / Screen | Priority |
|---|---|---|---|---|
| `FR-001` | Provide offline first-run setup collecting currency (`INR` default), cycle anchor day (`1–31`), first cash/bank account, and optional opening balance (recorded once as an `opening` event). | `F-001` | `RULE-004`, `SCR-001` | P0 |
| `FR-002` | Store all monetary values exclusively as signed/unsigned 64-bit integer minor units (`int` paise for INR). Reject decimal input beyond ledger scale. | `F-003` | `RULE-001` | P0 |
| `FR-003` | Encrypt the SQLite database at rest using `sqlite3mc` with a random 256-bit DEK stored in `flutter_secure_storage` (Android KeyStore). Enable `PRAGMA foreign_keys = ON` before queries. | `F-002` | `NFR-003`, `TST-001` | P0 |
| `FR-004` | Support creating, editing, archiving manual `bank` and `cash` accounts (`credit_card` pending `OD-11`), and manual `correction` balance adjustments (excluded from Income/Spending). Disallow hard deletion of any account referenced by posted `Posting` rows. | `F-004` | `RULE-004`, `SCR-010` | P0 |
| `FR-005` | Support creating, editing, reordering, and archiving flat custom categories plus a built-in `Uncategorized` bucket. Disallow hard deletion of referenced categories. *(Freeform tags deferred to V1.5.)* | `F-005` | `SCR-010` | P0 |
| `FR-006` | Render persistent One UI-inspired floating navigation capsule (`Home`, `Budget`, `Insights`, `History`) + detached `+` on `SCR-002`, `SCR-005`, `SCR-006`, and `SCR-007` **only**. Hide on `SCR-001`, `SCR-003`, `SCR-004`, `SCR-009`–`SCR-012`. | `F-006` | `SCR-002`, `SCR-005`–`SCR-007` | P0 |
| `FR-007` | Provide single-sheet Quick Add supporting `Expense`, `Income`, and `Transfer` modes, aligned currency + keypad, account selector, recent categories grid, collapsible `More` metadata (merchant, date, note, payment method), and fixed `Save` button above IME. | `F-007` | `SCR-003` | P0 |
| `FR-008` | Preserve Quick Add draft values (amount, mode, account, note) when returning from sub-pickers. Prevent category taps from silently flipping transaction mode. | `F-007` | `SCR-003` | P0 |
| `FR-009` | Enforce idempotent submission via UI in-flight lock **and** DB `UNIQUE(idempotency_key)` constraint so rapid double taps commit at most once. | `F-007`, `F-003` | `RULE-002` | P0 |
| `FR-010` | Provide Split Receipt Editor supporting 2+ category lines, manual allocation, live remaining/overallocated banner, `Add category`, `Assign remainder`, `Split evenly` (positive minor units, stable-order `+1` remainder), and split editing. | `F-008` | `RULE-002`, `RULE-003`, `SCR-004` | P0 |
| `FR-011` | Reject saving any purchase or edit where `sum(allocations) != abs(event_amount)` inside **both** UI and DB transaction (`±₹0.01` rejected). Guarantee no duplicate expense counting. | `F-008` | `RULE-002`, `SCR-004` | P0 |
| `FR-015` | Record internal transfers (`bank ↔ cash` and `bank ↔ bank`, including savings-labeled bank accounts) as 1 `Event` + 2 equal and opposite `Posting` rows atomically. Exclude from Spending and Income. Disallow deleting a single leg. | `F-010` | `RULE-005`, `T04` | P0 |
| `FR-016` | Display History grouped by `effective_local_date` with daily spending subtotals, search (title, merchant, category, note), and accessible basic filter chips (`Time Period`, `Category`, `Account`, `Type`). | `F-011` | `SCR-007` | P0 |
| `FR-017` | On category-filtered History, display both the **matched allocation amount** and the **full receipt total** with distinct labels; filtered subtotals sum matched allocations only. | `F-011` | `RULE-002`, `T01` | P0 |
| `FR-018` | Support editing and atomic **delete/void + Undo snackbar** from History. Never execute orphaned partial deletes. | `F-011` | `RULE-007` | P0 |
| `FR-019` | Display Dashboard (Home) hero (Today's/Cycle spend), remaining monthly budget, total owned balance, hide-amounts toggle, and recent activity using the **exact same reporting query** as Budget for the same period/scope. | `F-012` | `SCR-002` | P0 |
| `FR-020` | Compute budget cycles as half-open `[start, end)` calendar-date intervals clamped to month-end from the **original anchor day** each month (leap-year safe). | `F-013` | `RULE-008`, `T06` | P0 |
| `FR-021` | Support creating/editing monthly total limits and independent optional per-category caps. Never add category caps onto the total budget limit. | `F-013`, `F-014` | `RULE-009`, `E07` | P1 |
| `FR-022` | Render standardized simple budget status indicators (`On Track` `< T`, `Nearing Limit` `T <= exact ratio < 100%`, `Over Budget` `spent >= limit`; provisional default `T = 80%` pending `OD-03`), combining color + icon + text with half-up integer `%` display. Hide `%` and band when `limit == 0`. | `F-014` | `RULE-009`, `SCR-005` | P1 |
| `FR-024` | Render Insights `LineChart` of daily spending (elapsed empty days = `0`, future days blank) with explicit headroom, straight-segment fallback on volatile series, clamped tooltips, and tap-to-History drill-down. | `F-016` | `RULE-012`, `SCR-006`, `CH-01`–`CH-04` | P1 |
| `FR-025` | Render Insights `PieChart` with strictly positive slices (`Other` grouping for small slices), measured center overlay, empty state for zero data, accessible list equivalent, and tap-to-History drill-down. | `F-017` | `RULE-012`, `SCR-006`, `CH-05`–`CH-07` | P1 |
| `FR-026` | Gate app entry/resume via `local_auth` (`BiometricPrompt` + device credential fallback) with configurable timeout; never brick access if device lacks lock screen. Apply `FLAG_SECURE` default ON. | `F-018` | `SCR-009`, `SCR-012` | P0 |
| `FR-027` | Exclude database, WAL/SHM, staging, and prefs from Android Auto Backup & D2D transfer (`allowBackup="false"`, `data_extraction_rules.xml`, `backup_rules.xml`). | `F-018` | `NFR-002`, `TST-004` | P0 |
| `FR-028` | Export/restore versioned encrypted backups (`Argon2id` + `XChaCha20-Poly1305`) using an independent user passphrase. Restore into encrypted `.staging.sqlite`, validate integrity/counts/FKs/balances, preview, then swap atomically keeping `.rollback.sqlite` until next clean open. | `F-019` | `SCR-011`, `T09` | P0 |
| `FR-031` | Provide full Material 3 **light and dark themes** (following system or manual toggle in Settings) using WCAG 2.1 AA verified Sage & Amber tokens (`OD-02` sign-off required before implementation). | `F-020`, `F-029` | `DESIGN_SYSTEM.md`, `SCR-009` | P1 |

---

## 2. Deferred Requirements (Preserved for V1.5)

| ID | Requirement Summary | Deferred Feature | Target Stage |
|---|---|---|---|
| `FR-012` | Linked refunds referencing original purchase `Allocation` rows, enforcing `sum(refunded) <= original`. Exclude from Income. | `F-009` | V1.5 |
| `FR-013` | Reject editing an original purchase allocation below its already-refunded total unless adjusted/voided atomically. | `F-009` | V1.5 |
| `FR-014` | Cross-cycle refunds reducing spending in refund cycle, preserving negative net credits. | `F-009` | V1.5 |
| `FR-023` | Daily spending allowance net of unpaid scheduled bill reservations; atomic reservation clearing. | `F-015` | V1.5 |
| `FR-029` | Read-only CSV export with unencrypted warning *(deferred to V1.5 alongside `F-026` unless `OD-12` pulls it into V1.0)*. | `F-026` *(pending `OD-12`)* | V1.5 (pending `OD-12`) |
| `FR-030` | Local bill/daily reminder notifications (`inexactAllowWhileIdle`, `NotificationVisibility.private`) and configurable budget alert thresholds. | `F-038` / V1.5 alerts | V1.5 |

---

## 3. Nonfunctional Requirements (`NFR-xxx`)

| ID | Category | Requirement | Verification |
|---|---|---|---|
| `NFR-001` | **Offline & No-Network** | Zero `INTERNET` permission in `android/app/src/main/AndroidManifest.xml` (release APK). Zero analytics, telemetry, or remote font fetches. | Merged manifest inspection |
| `NFR-002` | **Privacy & Logs** | No amounts, merchants, notes, keys, or passphrases logged in release builds (`kReleaseMode`). Screenshots/recents masked by `FLAG_SECURE`. | Static audit + device test |
| `NFR-003` | **Data Integrity** | All multi-row writes are ACID-atomic inside Drift transactions. Cross-row invariants validated before commit. Zero orphaned rows. | `T01`–`T04`, `T06`, `E01`–`E02`, `E06`–`E09`, `E11` |
| `NFR-004` | **Recoverability** | Wrong password, corrupt archive, or process kill during restore leaves prior live ledger readable and unchanged. | `T09` device test |
| `NFR-005` | **Accessibility — Touch** | Every interactive control (including 4 nav tabs, `+`, chart list rows, filter chips) has minimum **`48dp × 48dp`** tap target. | Widget + TalkBack audit |
| `NFR-006` | **Accessibility — Text** | Support system font scaling up to **`2.0x`** without clipping, overlap, or `RenderFlex` overflow. Compact spacing activates `< 360dp` or `textScale >= 1.3x`. | `T10` golden/widget tests |
| `NFR-007` | **Accessibility — Contrast** | All body/label text meets WCAG 2.1 AA **`>= 4.5:1`** in **both light and dark themes**; UI components meet **`>= 3.0:1`**. `#ffc255` banned as text on light surfaces. | Automated token audit |
| `NFR-008` | **Accessibility — Screen Reader** | Navigation items, charts (with summary + accessible row list), and icons expose explicit `Semantics` labels, roles, and selected states. | TalkBack pass on Galaxy A16 |
| `NFR-009` | **Viewport Compatibility** | Full usability at **`320dp` logical width**, 3-button and gesture Android navigation bars, and IME keyboard open (`Save` always reachable). | `T10` tests |
| `NFR-010` | **Performance** | Pure-Dart ledger operations complete in `< 50ms` for typical monthly datasets; History/Insights queries target `60fps` on Galaxy A16. | Device profiling (Stage 2–3) |
| `NFR-011` | **Platform Support** | Android API `24` (minSdk) through `37` (AGP 8+); built on Windows 10/11 (64-bit) host. | Stage 0 & 3 build check |
| `NFR-012` | **Independent Implementation** | Zero copied source code or assets from Cashew, Actual Budget, or `fl_chart`. All transitive licenses recorded and MIT/permissive compatible. | `TKT-002` license check |

---

## 4. Core V1.0 Invariants (Must Never Be Violated)

1. `sum(Posting.amount_minor)` grouped by `account_id` (where `events.status = 'posted'`, including `opening` and `correction`) == account balance.
2. For `transfer`: exactly `2` `Posting` rows with `sum(amount_minor) == 0` and `0` `Allocation` rows.
3. For `purchase` and `income`: `sum(Allocation.amount_minor) == abs(Event Posting amount_minor)`.
4. No `Event` amount is ever added to `sum(Allocation.amount_minor)`.
5. Income strictly excludes `transfer`, `opening`, and `correction` events.
6. Category caps constrain the same spending pool as the monthly total limit (never summed together).

---

## 5. Failure Handling & Recovery Summary

| Failure Mode | Required Behaviour |
|---|---|
| Unbalanced split (`±₹0.01`) | Disable `Save` with live diff message; DB transaction rejects if bypassed. Zero rows written. |
| Forced DB write exception | SQLite rolls back transaction completely; show calm retry message; preserve user draft. |
| Rapid double-tap Save | UI guard + `UNIQUE(idempotency_key)` commits once; no duplicate rows. |
| Biometric lockout / unavailable | Fall back to device credential (`PIN`/pattern/password); if none enrolled, allow unlock with privacy warning. |
| Corrupt backup / wrong passphrase | Fail inside `.staging.sqlite`; delete temp files; keep live DB untouched (`T09`). |
| Process killed during restore swap | Next launch detects `.rollback.sqlite` / `restore_state.json` and recovers prior live DB cleanly. |
