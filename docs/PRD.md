# PRD.md — Mindful Spend Product Requirements Document

- **Version:** 2.0 (Revised Focused MVP Scope, Pre-Implementation)
- **Date:** 2026-12-31
- **Working Name:** Mindful Spend
- **Platform:** Android-first (Flutter + Dart, single runtime)
- **Primary Currency Default:** INR (`₹`, integer paise; single currency per ledger)

---

## 1. Product Focus & Target Users

**Mindful Spend is a focused personal expense tracker** — not a comprehensive financial management platform. Prioritize simplicity, financial accuracy, privacy, calm Sage & Amber UI/UX, and everyday usability.

| Persona | Core Problem | Job to Be Done |
|---|---|---|
| **Primary: Mixed-Basket Shopper** | One supermarket checkout mixes groceries, household supplies, and personal care. Existing trackers force 3 fake entries or lose category accuracy. | *"Record one real payment in seconds, split it across categories accurately, and see my real spending and budget remaining."* |
| **Secondary: Privacy-Conscious Manual Tracker** | Distrusts cloud-synced, SMS-reading, or ad-supported finance apps. Wants calm, offline, verifiable control of personal records. | *"Keep an encrypted ledger on my phone, track cash and bank balances honestly, and recover everything cleanly without creating an account."* |

---

## 2. Core V1.0 Task Loops

1. **Routine Single-Category Entry:** Tap detached `+` → enter amount → tap recent category → tap `Save`. *(Target hypothesis: < 5s median.)*
2. **Split Receipt Entry (Mandatory MVP):** Tap `+` → enter payment total (`₹2,450`) → open `Split` → assign lines (`Groceries ₹1,600`, `Household ₹650`, `Personal Care ₹200`) → live remainder hits `₹0.00` → `Save` (1 payment, 3 allocations).
3. **Internal Transfer:** Tap `+` → select `Transfer` → choose `Bank` → `Cash`, enter `₹500` → `Save` (1 event, 2 opposite postings; excluded from spending/income).
4. **Daily Check-In:** Open Home → see Today's/Cycle spend, Monthly budget remaining, Owned balance, and Recent activity.
5. **Backup & Restore:** Export versioned encrypted backup with recovery passphrase → reinstall → restore into encrypted staging → validate & preview → swap atomically.

---

## 3. Revised Scope by Release Stage (All 44 Canonical IDs Preserved)

| Stage | Count | Feature IDs | Goal |
|---|---:|---|---|
| **V1.0 — Core MVP** | **19** | `F-001`–`F-008`, `F-010`–`F-014`, `F-016`–`F-020`, **`F-029`** | Focused encrypted expense tracker, mandatory splits, transfers, monthly/category budgets, `fl_chart` insights, light & dark themes, backup recovery. |
| **V1.5 — Advanced Improvements** | **13** | **`F-009`**, **`F-015`**, `F-021`–`F-028`, `F-030`, `F-031`, **`F-038`** | Post-beta friction polish: linked refunds, daily allowance/bills, proportional splits, subcategories, rollover, templates, CSV import, recurring/subscriptions, calendar, widgets. |
| **V2.0+ — Advanced Features** | **8** | `F-034`–`F-037`, `F-039`, `F-040`, `F-042`, `F-043` | Future possibilities (not commitments): multi-currency, goals, lending/borrowing, credit card statements, UPI/SMS capture, OCR, E2EE sync, shared household. |
| **Removed (Recommended)** | **4** | `F-032`, `F-033`, `F-041`, `F-044` | Insufficient value or poor fit for a focused personal expense tracker. |
| **Total Canonical IDs** | **44** | `F-001` – `F-044` | Preserved verbatim for traceability. |

---

## 4. Canonical Feature ID Registry

> Effort estimates are **realistic solo-developer days** (`1 dev day = 8 focused engineering hours`), assuming Stage 0 toolchain is ready.

### 4.1 V1.0 — Core MVP (19 Features)

| Feature ID | Feature Name | Action vs. Prior Plan | Description | Stage | Priority | Complexity | Dependencies | Est. Effort | Acceptance Criteria |
|---|---|---|---|---|---|---|---|---|---|
| `F-001` | Local-Only First-Run Onboarding | Retained (Simple) | 3-step offline setup: currency (`INR`), cycle anchor day (`1–31`), first cash/bank account + optional opening balance. | V1.0 | P0 | Low | `F-002`, `F-003` | 0.75–1.25 d | Completes offline; creates 1 `opening` event excluded from Income/Spend; zero sign-in. |
| `F-002` | Encrypted Drift + `sqlite3mc` Ledger Engine | Retained | Local SQLite DB encrypted via `sqlite3` v3.x build hooks (`sqlite3mc`), DEK in `flutter_secure_storage`, `PRAGMA foreign_keys = ON`. | V1.0 | P0 | High | Stage 0 `TKT-003` | 2.0–4.0 d | Raw `.sqlite` header != `"SQLite format 3\0"`; FK violations rejected. |
| `F-003` | Integer Minor-Unit Schema (Simplified) | **Simplified** | Normalized `ledgers`, `accounts`, `categories`, `events`, `postings`, `allocations`, `budget_cycles`, `category_caps`, `app_preferences`, `schema_meta` using `int` paise. *(Drops `tags`, `event_tags`, `schedules`, `occurrences`, refund FKs.)* | V1.0 | P0 | Medium | `F-002` | 1.5–2.0 d | Zero `REAL`/`double` money columns; `UNIQUE(idempotency_key)`; `T01`–`T04` invariants pass. |
| `F-004` | Manual Cash & Bank Accounts & Archiving | **Simplified** | Create/edit/archive manual Bank and Cash accounts plus manual balance adjustments (`correction` events); balance derived from `Posting` rows (non-zero archived balances stay in total owned balance). *(Basic manual card kind pending `OD-11`.)* | V1.0 | P0 | Low | `F-003` | 1.0–1.5 d | Archived account hidden from Quick Add default, preserved in History & owned balance. |
| `F-005` | Flat Custom Categories & Uncategorized | **Simplified** | Create/edit/reorder/archive flat categories with icon & color; built-in `Uncategorized` bucket. *(Tags & `parent_id` UI deferred to V1.5.)* | V1.0 | P0 | Low | `F-003` | 0.75–1.25 d | Archived category keeps historic allocations intact; uncategorized spend stays visible. |
| `F-006` | One UI Floating Navigation Shell & Detached `+` | Retained | Persistent 4-tab capsule (`Home`, `Budget`, `Insights`, `History`, `64dp` h) + `12dp` gap + detached `64dp` amber `+` on top-level tabs only. | V1.0 | P0 | Medium | `F-001` | 1.0–2.0 d | Hidden on forms/Settings/Tools; every tab `>= 48dp` & TalkBack-labeled (`T10`). |
| `F-007` | Single-Sheet Quick Add | **Simplified** | Expense/Income/Transfer toggle, aligned INR + keypad, account chip, recent categories, collapsible `More` (merchant, date, note, payment method), fixed `Save` above IME. *(No tags/repeat schedules.)* | V1.0 | P0 | Medium | `F-003`–`F-006` | 2.0–3.0 d | Draft survives picker return; progressive CTA; double tap commits once (`T02`). |
| `F-008` | Multi-Category Split Receipt Editor | **Mandatory & Retained** | Manual category allocation, live remaining banner, `Add category`, `Assign remainder`, `Split evenly`, split editing, exact validation, no duplicate counting, atomic DB tx. *(No proportional split; no refund floor lock in V1.0.)* | V1.0 | P0 | High | `F-003`, `F-007` | 2.0–3.0 d | Rejects `±₹0.01` mismatch in UI & DB (`T02`); even split `₹100/3` = `[3334,3333,3333]` (`T03`). |
| `F-010` | Atomic Two-Leg Internal Transfers | Retained | `bank ↔ cash` and `bank ↔ bank` (including savings-labeled bank accounts) transfers stored as 1 `Event` + 2 opposite `Posting` rows; excluded from Spending & Income. | V1.0 | P0 | Medium | `F-003`, `F-004` | 1.0 d | Net owned delta = `0`, Spend = `0`, Income = `0` (`T04`); partial leg delete forbidden. |
| `F-011` | History, Search, Basic Filters, Edit & Void + Undo | **Simplified** | Date-grouped adaptive rows, daily subtotal, search (title/merchant/category/note), basic filter chips, edit, atomic void + Undo snackbar. *(Linked refund action deferred to V1.5 `F-009`.)* | V1.0 | P0 | Medium | `F-007`, `F-008`, `F-010` | 1.5–2.0 d | Category filter shows matched allocation + full receipt badge; void offers Undo. |
| `F-012` | Dashboard (Home) Summary | **Simplified** | Today's/Cycle spend hero, monthly budget remaining, total owned balance, hide-amounts toggle, recent activity (single shared query). *(No daily allowance or unpaid bills strip.)* | V1.0 | P0 | Low | `F-011`, `F-013` | 1.0 d | Reuses identical budget query as `SCR-005`; zero overlapping INR figures. |
| `F-013` | Clamped Monthly Budget Cycles & Total Limit | Retained | Half-open `[start, end)` calendar-date intervals with anchor day `1–31` clamped in short/leap months; create/edit monthly total limit. | V1.0 | P0 | Medium | `F-003` | 1.0–1.5 d | `T06`: 31st anchor in 2024 gives Feb 29 → Mar 31 cleanly; `0` limit hides `%`. |
| `F-014` | Category Caps & Simple Status Indicators | **Simplified** | Optional per-category spending caps constraining the same total pool; simple status bands (`On Track` / `Nearing Limit` / `Over Budget`, default `T = 80%`). *(Configurable/advanced alerts deferred to V1.5.)* | V1.0 | P1 | Low | `F-013` | 0.5–1.0 d | Half-up integer `%`; total pool unchanged by caps (`E07`); color + icon + text status. |
| `F-016` | Insights Spending Trend (`fl_chart` `LineChart`) | **Simplified** | Daily spending series, explicit headroom, zero-day support, straight-segment fallback, clamped tooltips, drill-down. *(Negative refund plotting activates with V1.5 `F-009`.)* | V1.0 | P1 | Medium | `F-011`, Stage 0 `fl_chart` | 1.5 d | `CH-01`–`CH-04` pass; TalkBack summary + tap opens filtered History. |
| `F-017` | Insights Category Ring (`fl_chart` `PieChart`) | **Simplified** | Positive slices, `Other` grouping, measured center overlay, accessible list equivalent, drill-down. *(Negative `Credits` row activates with V1.5 `F-009`.)* | V1.0 | P1 | Medium | `F-011`, Stage 0 `fl_chart` | 1.5 d | Zero data shows empty state; `CH-05`–`CH-07` pass. |
| `F-018` | Lock Gate, `FLAG_SECURE` & Backup Exclusion | Retained | `local_auth` BiometricPrompt + device credential fallback, configurable timeout, `FLAG_SECURE` default ON, `allowBackup="false"` + XML rules. | V1.0 | P0 | Medium | `F-002` | 1.5 d | `FlutterFragmentActivity` configured; no-PIN fallback safe; D2D excluded. |
| `F-019` | Encrypted Backup & Staged Atomic Restore | **Simplified** | Versioned `Argon2id` + `XChaCha20-Poly1305` backup, restore to encrypted `.staging.sqlite` → validate → preview → atomic swap w/ rollback. *(CSV export pending `OD-12`.)* | V1.0 | P0 | High | `F-002`, `F-003` | 3.0–4.0 d | Wrong password, corrupt file, or killed swap leaves live ledger intact (`T09`). |
| `F-020` | Essential Settings, Local Tools & Light Theme | **Simplified** | Clean Settings groups (M3 sage switches), Avatar→Local Tools hub (Accounts, Categories, Backup), WCAG-verified light theme. *(Local reminder notifications deferred to V1.5.)* | V1.0 | P1 | Low–Medium | `F-006`, `F-014` | 1.0–1.5 d | Zero `#ffc255` text on light canvas; zero Pro/cloud/notification clutter. |
| **`F-029`** | **Dark Theme (Candidate Palette, `OD-02` Pending)** | **PROMOTED (V1.5 → V1.0)** | Full Material 3 dark theme using Sumit-approved surface/text/chart tokens (candidate ramp pending `OD-02`), toggleable in Settings + system follow. | **V1.0** | P1 | Medium | `OD-02`, `F-020` | 1.5–2.0 d | All dark pairs `>= 4.5:1` (text) / `>= 3.0:1` (UI); golden tests pass. |

**Estimated V1.0 Solo-Dev Total:** **`26.0–36.5 dev days`** *(1 dev day = 8 focused hours; excludes Stage 0 hardware/prototype buffer of `2.0–4.0 d` and beta testing).*

---

### 4.2 V1.5 — Advanced Improvements (13 Features)

> Full specifications in [`docs/planning/ADVANCED_IMPROVEMENTS.md`](planning/ADVANCED_IMPROVEMENTS.md).

| Feature ID | Feature Name | Previous Stage | Est. Effort | Dependencies | Summary |
|---|---|---|---|---|---|
| **`F-009`** | **Advanced Linked & Partial Refunds** | V1.0 → **V1.5** | 1.5–2.5 d | `F-003`, `F-008` | Multi-line linked refunds, refundable caps, cross-cycle negative credits (`SCR-008`, DB `v2` migration). |
| **`F-015`** | **Daily Spending Allowance & Scheduled Bill Reservations** | V1.0 → **V1.5** | 1.5–2.0 d | `F-013`, `F-010` | `max(0, remaining - unpaid) ~/ daysLeft`, `schedules`/`occurrences` tables, atomic bill clearing. |
| `F-021` | Proportional Remainder Split (Hamilton) | V1.5 | 0.5–1.0 d | `F-008`, `OD-07` | Tax/discount distribution via largest-remainder. |
| `F-022` | 2-Level Nested Subcategories UI | V1.5 | 1.5–2.0 d | `F-005` | Expose nullable `parent_id` in picker & roll-up reports. |
| `F-023` | Optional Per-Category Budget Rollover | V1.5 | 2.0 d | `F-013`, `F-014` | Opt-in carry of unspent/overspent category balance. |
| `F-024` | Smart Merchant Category Suggestions | V1.5 | 1.0 d | `F-007` | Non-destructive last-category pre-fill chip per merchant. |
| `F-025` | Quick Entry Templates & Shortcuts | V1.5 | 1.0 d | `F-007` | Saved presets for frequent routine entries. |
| `F-026` | CSV Import with 3-Pass Deduplication | V1.5 | 3.0–4.0 d | `F-003`, `F-019` | Preview + `imported_id` / `±7d` fuzzy dedup. |
| `F-027` | Statement Reconciliation Locks | V1.5 | 1.5 d | `F-011`, `F-026` | `cleared` / `reconciled` flags protecting matched rows. |
| `F-028` | Equal-Elapsed-Period Comparisons & Savings Rate | V1.5 | 1.0 d | `F-016`, `F-017` | Fair MTD comparison + zero-income guard. |
| `F-030` | Spending & Scheduled Bills Calendar View | V1.5 | 2.0 d | `F-015` | Month grid for due dates and daily spending. |
| `F-031` | Android Home Screen Widgets | V1.5 | 2.0–3.0 d | `F-015`, `F-018` | Quick Add launcher & privacy-aware glance widget. |
| **`F-038`** | **Recurring Expense & Subscription Management** | V2.0+ → **V1.5** | 2.0–3.0 d | `F-015` | Dedicated recurring services hub, renewal alerts, amortized monthly/annual cost. |

*Deferred V1.0 sub-capabilities also tracked for V1.5:* Freeform tags (`tags`/`event_tags` from `F-005`), configurable/advanced budget alerts & local reminder notifications (`F-014`/`F-020`), and Dashboard customization.

---

### 4.3 V2.0+ — Advanced Features (8 Future Possibilities)

> Full specifications in [`docs/planning/ADVANCED_FEATURES.md`](planning/ADVANCED_FEATURES.md). **Not guaranteed commitments.**

`F-034` Multi-Currency & FX · `F-035` Savings Goals · `F-036` Lending & Borrowing / IOUs · `F-037` Advanced Credit Card Statements · `F-039` Automatic UPI/SMS Detection · `F-040` On-Device Receipt OCR · `F-042` Optional E2EE Cloud Sync & Multi-Device · `F-043` Shared Household Expenses.

---

### 4.4 Recommended for Removal (4 Features)

| Feature ID | Feature Name | Previous Stage | Reason for Recommended Removal |
|---|---|---|---|
| `F-032` | Batch Split & Edit Enhancements | V1.5 | High invariant risk across splits/refunds for minimal everyday personal-tracker value. |
| `F-033` | Off-Budget / Tracking & Investment Accounts | V2.0+ | Expands scope from a focused expense tracker into a net-worth/wealth platform. |
| `F-041` | Voice-Based Expense Entry | V2.0+ | High complexity, accent/Hinglish/amount ambiguity, `RECORD_AUDIO` permission & APK bloat for a `< 5s` tap flow. |
| `F-044` | Optional Supporter / Pro Tier | V2.0+ | Premature monetization/billing complexity (`INTERNET` permission) for a local-first personal tool. |

---

## 5. Explicit Non-Goals (V1.0)

- No user accounts, cloud sign-in, remote analytics, crash telemetry, or ad SDKs.
- No open-banking / Plaid / AA bank integrations, SMS reading, OCR, or voice parsing.
- No recurring schedules, subscriptions, daily allowance forecasting, or local push reminders.
- No advanced linked partial refund chains (`OD-10` tracks simple refund handling choice).
- No proportional tax/discount split algorithms (manual, assign remainder, and even split only).
- No investment tracking, multi-currency FX, lending/borrowing, or mandatory envelope budgeting.

---

## 6. Measurable V1.0 Acceptance Gates

1. All **19 V1.0 features** trace to passing domain, DB, widget, and device tests ([`docs/TESTING.md`](TESTING.md)).
2. Exact reconciliation on `T01`–`T04`, `T06`, `E01`–`E02`, `E06`–`E09`, `E11` (zero off-by-one-paisa errors, zero double counting).
3. Stage 0 Galaxy A16 proof (`G-01`–`G-06`): encrypted DB unreadable without DEK, `T09` restore survives wrong password/corrupt file/kill.
4. Merged release manifest contains **no** `INTERNET` permission.
5. `T10`: `320dp` width, `2.0x` font scale, IME open, light & dark themes, gesture + 3-button nav pass with zero clipped text or unreachable `Save`.

---

## 7. Open Product Decisions

Tracked centrally in [`PROGRESS.md`](../PROGRESS.md) §2 (`OD-01`–`OD-12`).
