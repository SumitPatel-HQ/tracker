# RESEARCH.md — Mindful Spend Evidence Ledger & Decisions

- **Date:** 2026-12-31 (MVP Scope Restructured)
- **Working Name:** Mindful Spend (Android-first, local-only personal expense tracker)
- **Evidence Boundary:** Static source inspection of commit-pinned GitHub repositories, official platform documentation, `deisgn_insop/DESIGN.md`, and 6 supplied `.png` mockups. **No application code exists, no packages were installed, no apps were executed, and no live usability tests were run.** Competitor research from Waves 1–2 is preserved as-is and not repeated.

---

## 1. Executive Verdict

Build **Mindful Spend** as a **focused, calm, single-runtime Flutter + Dart Android-first personal expense tracker** backed by an encrypted **Drift + `sqlite3mc`** local-only ledger using **integer minor units (paise)**. Center the V1.0 MVP on one repeatable everyday habit:

> Record **one real payment** in seconds, split it across multiple categories when shopping (with exact integer validation and no duplicate counting), track cash/bank accounts and monthly/category budgets, and view calm `fl_chart` spending insights — all offline, encrypted, with light & dark themes and zero account sign-in.

**Scope restructuring note (2026-12-31):** The initial 20-feature V1.0 plan included several non-essential workflows (linked cross-cycle partial refunds, daily spending allowance with scheduled bill reservations, local reminder notifications, and tags) while deferring dark theme. V1.0 is now restructured to **19 focused core features**, promoting **Dark Theme (`F-029`)** into V1.0 and deferring **Linked Refunds (`F-009`)**, **Daily Allowance & Bill Reservations (`F-015`)**, **Local Reminders**, and **Tags** to V1.5. **Multi-category split transactions (`F-008`) remain mandatory in V1.0.**

Choosing `fl_chart` requires Flutter, which supersedes the earlier Expo/React Native stack (`Expo Router`, `Expo SQLite`, `Reanimated`). A second embedded UI runtime just for charts is rejected as unnecessary build and testing overhead.

---

## 2. Commit-Pinned Evidence Ledger (Preserved Read-Only)

Every code finding cited across `docs/` is pinned to an immutable commit SHA (upgraded from default-branch blob prefixes in [`MINDFUL_SPEND_AUDIT.md`](MINDFUL_SPEND_AUDIT.md)).

| ID | Repository / Source | Pinned Commit / Ref | Key Files & Lines | Audit Source |
|---|---|---|---|---|
| **C-UI** | `jameskokoska/Cashew` | `9cfbe50c16d95429891d44faf5f2c77a3abdb93b` (`main`) | `budget/lib/pages/addTransactionPage.dart#L186-L234`, `#L391-L404`, `#L786-L949`, `#L2096-L2135`; `navigationFramework.dart`; `bottomNavBar.dart`; `billSplitter.dart#L39-L98` | [`audit/01-cashew-ui.md`](audit/01-cashew-ui.md) |
| **C-DB** | `jameskokoska/Cashew` | `9cfbe50c16d95429891d44faf5f2c77a3abdb93b` (schema v46) | `budget/lib/database/tables.dart#L76-L115`, `#L273-L286`, `#L353-L390`, `#L3427-L3593`, `#L6028-L6111`, `#L6465-L6787`, `#L7470-L7568`; `upcomingTransactionsFunctions.dart#L21-L132` | [`audit/02-cashew-money.md`](audit/02-cashew-money.md) |
| **A-FIN** | `actualbudget/actual` | `4a53775f8c89a9fc1e77ea94d1a5467213394d4e` (`master`) | `packages/loot-core/src/shared/transactions.ts#L16-L115`, `#L256-L368`, `#L389-L449`; `TransactionsTable.tsx#L3965-L4095`; `server/db/index.ts#L272-L282` | [`audit/03-actual-money.md`](audit/03-actual-money.md) |
| **A-DOCS** | Actual Budget official docs | Commit unavailable (accessed 2026-12-30) | [Split Transactions](https://actualbudget.org/docs/transactions/split-transactions/), [Transfers](https://actualbudget.org/docs/transactions/transfers/), [Importing](https://actualbudget.org/docs/transactions/importing/) | [`audit/03-actual-money.md`](audit/03-actual-money.md) |
| **F-CHT** | `imaNNeo/fl_chart` (`1.3.2`, MIT) | `709fe5789f859680098764fd124abe41b06b3673` (`main`) | `pubspec.yaml#L1-L21`; `LICENSE#L1-L21`; `line_chart_data.dart#L52-L65`, `#L211-L245`, `#L1090-L1150`; `line_chart_painter.dart#L152-L215`, `#L632-L659`, `#L1128-L1140`; `pie_chart_data.dart#L36-L56`, `#L170-L195`; `pie_chart_painter.dart#L108-L165`, `#L817-L855` | [`audit/04-charts.md`](audit/04-charts.md) |
| **D-VIS** | Local design inputs (`deisgn_insop/`) | Local disk snapshot (2026-12-30) | `DESIGN.md`, `dashboard.png`, `history.png`, `screen.png`, `quick add.png`, `aetting.png`, `insight.png` | [`audit/05-screens.md`](audit/05-screens.md) |
| **P-PLT** | Flutter / Drift / Android official docs | Commit unavailable (accessed 2026-12-30) | `pub.dev` metadata, `drift.simonbinder.eu`, `docs.flutter.dev`, `developer.android.com` | [`audit/06-platform.md`](audit/06-platform.md) |

---

## 3. Prior Research Summary (Context Only)

Per [`MINDFUL_SPEND_AUDIT.md`](MINDFUL_SPEND_AUDIT.md) §3, earlier background notes covered:
- **Cashew** (flexible budgets, recurring records), **Actual Budget** (mature transaction/split workflows), **Bagels** (templates/shortcuts), **My Expenses** (account management), **MoneyWallet** (conventional mobile UI).
- GitLab examples: **Pocket Envelopes** (forecasting), **CoinCompass** (fixed/variable), **MyExpenses copy** (exchange formats).
- Store context: **FinArt** (auto capture), **Daily Hisab** (local manual tracking), **Spense** (daily allowance).

*Boundary:* No new competitor survey was conducted. Popularity does not establish correctness, market size, or willingness to pay.

---

## 4. Classified Decisions & Assumptions

### User Decisions (Confirmed by Sumit)
- Mindful Spend is primarily a **personal expense tracker**, not a comprehensive financial management platform.
- Sage & Amber visual direction (`DESIGN.md` family) with **both light and dark themes in V1.0 (`F-029`)**.
- Samsung One UI-inspired separate 4-tab floating capsule (`Home`, `Budget`, `Insights`, `History`) + detached `+` button.
- **Mandatory in V1.0:** Native multi-category split transactions (1 payment → N categories; manual allocation, live remaining, assign remainder, even split, split editing, exact validation, no duplicate counting, atomic DB operations; **no proportional split in V1.0**).
- Cashew as UI & money reference; Actual Budget as selective money reference (do **not** adopt Actual's entire accounting system).
- `fl_chart` for charts → single **Flutter + Dart** runtime (superseding Expo/React Native).
- Local-only architecture, no mandatory auth or backend, user control of data, independent implementation.

### Observed Facts (From Pinned Sources)
- **Cashew** stores `real()` IEEE-754 floats, lacks a multi-category split table (`billSplitter.dart` is person-to-person JSON), uses a `second: 30/31` transfer pairing hack and magic `"0"` category for balance corrections, allows partial `"only-current"` transfer deletion with no Undo, and has no financial unit tests in `budget/test/`.
- **Actual Budget** uses integer minor units, soft-persists unbalanced splits via `SplitTransactionError`, uses `Math.floor` + round-robin `±1` for remainder distribution (not Hamilton), clears parent categories on transfers inside the same scope, and uses 3-pass import deduplication.
- **`fl_chart 1.3.2`** is MIT-licensed (Dart `>=3.6.2 <4.0.0`, Flutter `>=3.27.4`), uses a signed-delta heuristic for `preventCurveOverShooting`, defaults tooltip `fitInsideHorizontally/Vertically` to `false`, does **not** reject negative `PieChartSectionData.value`, and has zero `Semantics` definitions in the 6 inspected chart files.
- **SQLite packaging:** `sqlite3_flutter_libs` (`0.6.0+eol`) and `sqlcipher_flutter_libs` (`0.7.0+eol`) are EOL for `sqlite3` v3.x. `sqlite3` v3.x build hooks (`source: sqlite3mc`) are the current primary candidate.
- **Workspace & mockups:** Zero app code exists in `expencetracker/`. `deisgn_insop/` contains 6 `.png` files and is missing several flows (onboarding, split editor, dark mode, backup/restore, profile/local tools). Mockups contain verified WCAG contrast failures (`#ffc255` on `#f4fcf0` = `1.53:1`) and arithmetic contradictions (`screen.png` `-$45.00`, `insight.png` `$400.50` gap).

### Proposed Defaults (Pending Sumit Confirmation)
- Android-first, local-only, no sign-in, no analytics, INR default, single currency per ledger.
- Flat custom categories + built-in `Uncategorized` bucket in V1.0 (subcategories `F-022` and freeform tags deferred to V1.5).
- Manual `bank` and `cash` accounts in V1.0 (pending `OD-11` regarding basic manual credit card accounts).
- Default budget status threshold `T = 80%` (`On Track` / `Nearing Limit` / `Over Budget`), half-up integer `%` rounding.
- `FLAG_SECURE` default ON (user-toggleable with warning).
- Sage `#4D6450` chart stroke + Amber `#FFC255` peak marker (`OD-01`).
- Straight-segment fallback (`isCurved: false`) on volatile series.
- Encrypted backup via `Argon2id` + `XChaCha20-Poly1305` with staged atomic restore (`T09`).

### Open Product Decisions (Tracked in [`PROGRESS.md`](../PROGRESS.md) §2)
- **`OD-01`** Insights line chart stroke (`#4D6450` sage vs `#7E5700` amber)
- **`OD-02`** Dark-mode hex token approval (**now blocks V1.0 `F-029` implementation**)
- **`OD-03`** Default budget status threshold `T = 80%`
- **`OD-04`** Confirm flat categories only in V1.0 (2-level hierarchy `F-022` & tags deferred to V1.5)
- **`OD-05`** `FLAG_SECURE` default ON with opt-out toggle
- **`OD-06`** Bell icon destination on Dashboard (hidden in V1.0 until V1.5 alerts ship, or simple summary)
- **`OD-07`** Hamilton largest-remainder for V1.5 proportional split (`F-021`)
- **`OD-08`** Confirm no legacy code/data outside `expencetracker/`
- **`OD-09`** Confirm Android-only scope (no iOS / monetization in roadmap)
- **`OD-10`** *(New)* V1.0 simple refund handling while advanced linked/partial refunds (`F-009`) are deferred to V1.5
- **`OD-11`** *(New)* Basic manual `credit_card` account kind in V1.0 vs strictly `bank` & `cash`
- **`OD-12`** *(New)* Lightweight CSV export in V1.0 (`F-019`) vs deferring to V1.5 alongside CSV import (`F-026`)

### Evidence Gaps Blocking Specific Stages
1. No Flutter SDK build or `pubspec.lock` resolution exists yet (blocks Stage 0 exit `G-01`).
2. `sqlite3mc` Windows→Android NDK/hook build is unproven (blocks real user data entry `G-02`/`G-03`).
3. Physical-device lock fallback & restore/rollback (`G-04`/`G-05`/`T09`) are unproven (blocks recovery claims).
4. Merged release-manifest no-network check (`G-06`) is unexecuted (blocks zero-traffic claims).
5. External legacy repo/data outside `expencetracker/` is unconfirmed (`OD-08`).
6. Dark-mode hex palette needs visual preview approval before `F-029` implementation (`OD-02`).

---

## 5. Beta Validation Hypotheses (Unmeasured)

Following Stage 3, recruit **15–30 Android users** (or personal dogfood + small beta) using **synthetic receipts only** on a **Galaxy A16** and a `320dp`-class viewport:

| Hypothesis | Proposed Target | Metric (Privacy-Preserving) |
|---|---|---|
| Repeat single-category entry speed | Median **< 5 seconds** | Task timer (synthetic receipt) |
| First-time 3-category split completion | **≥ 9 of 10** unaided | Pass/fail observation |
| Accounting accuracy | **0 reconciliation errors** | Automated ledger invariant check |
| Error recovery confidence | Users fix wrong category/amount without duplicating | Observed task success + Undo use |

*Note:* All targets above are **hypotheses**, not measured claims.
