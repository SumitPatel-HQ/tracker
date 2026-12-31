# H2 · Cashew Financial Behaviour & Database Schema Audit

**Thread:** H2 · Cashew financial behaviour  
**Model:** Gemini Helium (Antigravity)  
**Target Repository:** `jameskokoska/Cashew`  
**Pinned Commit / Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b` (`main`, committed 2026-03-09T01:35:16Z)  
**Schema Version Inspected:** `schemaVersionGlobal = 46`  
**Scope Boundary:** Static code review of `jameskokoska/Cashew` financial logic, Drift database schema, transaction lifecycle, recurring/due-date handling, balance/limit aggregations, rounding, date semantics, and test coverage only. No competitor apps were surveyed, no Cashew runtime was executed, and no production app code was written.

---

## 1. Executive Summary

Cashew stores all monetary records in a single flat `Transactions` table using IEEE-754 floating-point `real()` columns, with one `categoryFk` and one optional `subCategoryFk` per transaction row. There is **no multi-category split allocation table or logic** anywhere in the inspected schema, transaction save path, or test suite; the existing `billSplitter.dart` feature is a person-to-person expense calculator backed by JSON (`BillSplitterItem` / `SplitPerson`), unrelated to receipt category allocation.

A posted purchase flows reactively through Drift SQLite stream queries that sum `transactions.amount` filtered by `paid = true`, wallet FK, time range, category hierarchy, and `BudgetTransactionFilters`. Several design patterns are valuable references (explicit filter flags separating income, debt/credit, and balance corrections; independent `CategoryBudgetLimits`; predictable recurring keys for duplicate avoidance), while several implementation choices introduce accounting hazards that Mindful Spend must **reject or adapt** (real-valued money storage, non-atomic writes/unpays, inverted `paid` semantics on credit/debt, magic `"0"` category for balance corrections, ±1-second transfer pairing fallback, and `DateTime` month-overflow in recurring/budget cycles).

---

## 2. End-to-End Trace: A Posted Purchase Through Cashew

| Stage | What Happens in Cashew | Key Source |
|---|---|---|
| **1. Construction** | `AddTransactionPage.createTransaction()` builds a single `Transaction` object with signed `double amount` (negative for expense, positive for income), `categoryFk`, optional `subCategoryFk`, `walletFk`, `dateCreated`, and `paid = (selectedType == null)` for normal transactions. | `addTransactionPage.dart#L620-L665` |
| **2. Validation & Write** | `database.createOrUpdateTransaction()` clamps amount to `±999999999999`, rejects `NaN`/`Infinity`, forces sign polarity for `credit`/`debt`, tweaks seconds to `:30`/`:31` when `categoryFk == "0"`, touches `dateTimeModified` on the referenced category (and subcategory), optionally pushes to Firestore sync, and executes `into(transactions).insert(..., mode: InsertMode.insertOrReplace)`. Writes are **not** wrapped in a single Drift DB transaction. | `tables.dart#L3427-L3593` |
| **3. Wallet Balance** | There is no cached balance column on `Wallets`. `watchTotalOfWalletNoConversion()` and `watchTotalWithCountOfWallet()` dynamically sum `transactions.amount` where `paid == true` and `walletFk == wallet.walletPk`. Balance corrections (`categoryFk == "0"`) are included when `isIncome == null`. Multi-wallet totals multiply each wallet's SQL sum by an exchange-rate ratio converted through USD. | `tables.dart#L6706-L6787`, `currencyFunctions.dart#L42-L90` |
| **4. Budget & Summaries** | `watchTotalOfBudget()` runs per-wallet `SUM(amount)` filtered by `paid == true`, `onlyShowBasedOnTimeRange()`, `isInCategory()`, `onlyShowBasedOnWalletFks()`, `onlyShowIfNotBalanceCorrection()`, `onlyShowIfFollowsFilters()`, `onlyShowBasedOnIncome()`, and exclusion lists, then merges streams in Dart via `totalDoubleStream`. | `tables.dart#L6465-L6543` |
| **5. Category Limits** | `CategoryBudgetLimits` rows link `(categoryFk, budgetFk, walletFk)` to a `real()` `amount`, interpreted either as an absolute cap (`isAbsoluteSpendingLimit == true`) or percentage (`false`) in `watchTotalOfCategoryLimitsInBudgetWithCategories()`. `watchTotalSpentInEachCategoryInTimeRangeFromCategories()` joins categories and optional limits; when `showAllSubcategories` is enabled in `watchTotalSpentInTimeRangeHelper()`, subcategory totals are subtracted from the parent main category total to avoid double counting. | `tables.dart#L376-L390`, `tables.dart#L5516-L5571`, `tables.dart#L6550-L6660`, `spendingSummaryHelper.dart#L43-L120` |
| **6. Recurring / Paid States** | Marking a recurring row paid (`markAsPaid()`) **mutates the same row**: sets `paid = true`, overwrites `dateCreated` with `DateTime.now()` (unless `markAsPaidOnOriginalDay` is enabled), stores the old due date in `originalDateDue`, flags `createdAnotherFutureTransaction = true`, and spawns a new unpaid future row with predictable key `$originalKey::predict::$n`. | `upcomingTransactionsFunctions.dart#L21-L132`, `#L195-L210`, `#L297-L333` |
| **7. Corrections / Edits / Deletes** | Editing a balance transfer leg prompts to update its paired leg via `updateCloselyRelatedBalanceTransfer()`, locating it by `pairedTransactionFk` or falling back to opposite polarity + `categoryFk == "0"` within ±1 second. Deleting a single row (`deleteTransaction()`) logs a `DeleteLog` and removes the row; paired leg deletion is caller-prompted in `deleteTransactionPopup()`. Unpaying a transaction (`openUnpayPopup()`) deletes the row and re-inserts a copy with `paid = false` non-atomically. | `addTransactionPage.dart#L472-L552`, `#L3438-L3525`; `tables.dart#L4880-L4902`, `#L7470-L7568`; `upcomingTransactionsFunctions.dart#L522-L554` |

---

## 3. True Multi-Category Split Allocations Investigation

**Finding:** **Absent from all inspected code and tests.**

- **Hierarchy vs. Split Receipt:** `Transactions` has a single `categoryFk` (required) and a single nullable `subCategoryFk` (`tables.dart#L281-L286`). Categories are self-referenced via `mainCategoryPk` (`tables.dart#L353-L357`). A purchase can therefore belong to **one main category and optionally one nested subcategory** (for example, `Food → Groceries`). It **cannot** represent a single ₹2,450 supermarket payment divided across independent categories (`Groceries ₹1,600`, `Household ₹650`, `Personal Care ₹200`).
- **Disambiguation of `billSplitter.dart`:** Cashew includes `budget/lib/pages/billSplitter.dart` (1,790 lines), which models `BillSplitterItem` containing `List<SplitPerson>` (each with `name` and `percent`), serialized to JSON (`billSplitter.dart#L39-L98`). This is a **person-to-person bill-splitting calculator** and does not create multi-category allocations or write split rows into `Transactions`.
- **Tests:** `budget/test/` contains only `budget/test/widget_test.dart` (the 29-line default Flutter counter smoke test template, commented out). There are no unit or database tests for splits, balances, category limits, rounding, or date cycles.
- **Uncertainty Statement:** Search covered the repository tree at `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`, `tables.dart`, `addTransactionPage.dart`, `billSplitter.dart`, `spendingSummaryHelper.dart`, `categoryLimits.dart`, `upcomingTransactionsFunctions.dart`, `currencyFunctions.dart`, `functions.dart`, and `budget/test/`. No hidden split-allocation table exists in schema v46. Any user-facing workaround in Cashew (such as manually creating multiple separate transactions with the same merchant) was not observed as a dedicated data model.

---

## 4. Material Findings Ledger

Each finding below is pinned to commit `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`.

### F1 · Single-category + optional subcategory schema (no multi-category split)
- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [tables.dart#L273-L286](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/database/tables.dart#L273-L286)
- **Line range:** 273–286 (also `Categories.mainCategoryPk` at 353–357)
- **Observed behaviour:** `Transactions` defines one `categoryFk` and one nullable `subCategoryFk`. `createOrUpdateTransaction()` (lines 3482–3489) even auto-swaps `categoryFk` and `subCategoryFk` if a subcategory was placed in `categoryFk`.
- **Inference:** Cashew models a two-level category taxonomy, not arbitrary one-payment-to-many-category receipt allocations.
- **Proposed decision:** **Reject** flat single-category transaction rows; **Adopt** Mindful Spend's separate `Allocation` table (even for one-category purchases) so splits and single purchases share one invariant (`sum(allocations) == abs(eventAmount)`).
- **Confidence:** High
- **Proposed test:** T01 (₹2,450 supermarket receipt split into ₹1,600 / ₹650 / ₹200 with one bank posting and three allocation rows) and T02 (reject ±1 paisa mismatch).

---

### F2 · `billSplitter.dart` is person-splitting, not category allocation
- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [billSplitter.dart#L39-L98](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/billSplitter.dart#L39-L98)
- **Line range:** 39–98
- **Observed behaviour:** Defines `BillSplitterItem` (item `name`, `double cost`, `bool evenSplit`, `List<SplitPerson> userAmounts`) serialized via `toJson()`/`fromJson()`. It does not reference `categoryFk` or `Transactions`.
- **Inference:** Any reference to Cashew's "bill splitter" must not be conflated with multi-category receipt allocation.
- **Proposed decision:** **Reject** as a category-split pattern (out of scope for single-user personal budgeting).
- **Confidence:** High
- **Proposed test:** None required for v1; verify documentation does not cite Cashew `billSplitter` as multi-category split evidence.

---

### F3 · Floating-point (`real()`) monetary columns & rounding semantics
- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [tables.dart#L279-L280](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/database/tables.dart#L279-L280)
- **Line range:** 279–280 (`Transactions.amount`), 380 (`CategoryBudgetLimits.amount`), 427 (`Budgets.amount`), 521 (`Objectives.amount`); formatting in [functions.dart#L170-L212](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/functions.dart#L170-L212)
- **Observed behaviour:** All stored amounts are SQLite `REAL` (64-bit IEEE-754 floats). Exchange-rate transfers convert via `double.parse((ratio).toString())` (`tables.dart#L7548-L7562`). Display rounding in `convertToMoney()` uses `double.parse(amount.toStringAsFixed(numberDecimals))` and `absoluteZero()` to mask `-0.0`.
- **Inference:** Accumulating many decimal values (e.g., `0.1 + 0.2`) or performing repeated multi-currency conversions risks binary floating-point drift, `-0.0` edge cases, and exact-sum split failures (`99.99999999999999 != 100.0`).
- **Proposed decision:** **Reject** floating-point storage and arithmetic. **Adapt** by storing all monetary values as integer minor units (paise for INR) and converting to `double` strictly at display/chart rendering boundaries.
- **Confidence:** High
- **Proposed test:** T02 (exact ±1 paisa boundary rejection) and T03 (`₹100.00` split evenly across 3 lines produces exact integer allocation `3334 + 3333 + 3333` paise = `10000`).

---

### F4 · Default budget transaction filters & balance correction magic ID
- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [tables.dart#L76-L115](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/database/tables.dart#L76-L115)
- **Line range:** 76–115, [tables.dart#L6028-L6111](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/database/tables.dart#L6028-L6111), and [tables.dart#L6259-L6265](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/database/tables.dart#L6259-L6265)
- **Observed behaviour:** `isFilterSelectedWithDefaults()` disables `includeIncome`, `includeDebtAndCredit`, and `includeBalanceCorrection` by default inside budgets. However, `onlyShowIfNotBalanceCorrection()` uses the magic sentinel `categoryFk == "0"` and explicitly **includes** balance corrections whenever `isIncome == null` (net totals).
- **Inference:** Separating non-consumption flows from spending totals is sound, but relying on a magic category PK (`"0"`) and implicit `isIncome == null` overloading creates ambiguity between "net account movement" and "consumption spending."
- **Proposed decision:** **Adopt** the principle of excluding income, transfers, opening balances, and balance corrections from spending budgets; **Reject** magic `"0"` category IDs—use an explicit `EventKind` enum (`purchase`, `refund`, `income`, `transfer`, `opening`, `correction`).
- **Confidence:** High
- **Proposed test:** T04 (bank-to-cash transfer and credit card repayment leave net balances unchanged and add ₹0 to spending and income).

---

### F5 · Non-atomic writes, destructive category deletes & unpay delete-reinsert
- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [tables.dart#L3427-L3593](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/database/tables.dart#L3427-L3593)
- **Line range:** 3427–3593 (`createOrUpdateTransaction`), 4963–5007 (`deleteCategory`), 5032–5046 (`deleteCategoryBudgetLimits*`), [upcomingTransactionsFunctions.dart#L536-L552](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/struct/upcomingTransactionsFunctions.dart#L536-L552)
- **Observed behaviour:**
  1. `createOrUpdateTransaction()` performs multiple sequential DB awaits (updating category `dateTimeModified`, subcategory `dateTimeModified`, optional shared-budget delete/re-insert, then transaction insert) without a SQLite transaction wrapper.
  2. `openUnpayPopup()` calls `deleteTransaction()` followed by a separate `createOrUpdateTransaction()` with `paid: false`.
  3. `deleteCategory()` hard-deletes all transactions belonging to that category (`deleteCategoryTransactions()`).
  4. `deleteCategoryBudgetLimitsInBudget()` and `deleteCategoryBudgetLimitsInCategory()` both write `DeleteLogType.TransactionAssociatedTitle` instead of `DeleteLogType.CategoryBudgetLimit` (copy-paste bug).
- **Inference:** Mid-write crashes or exceptions can leave orphaned state or permanently lost transactions. Hard-deleting categories wipes ledger history.
- **Proposed decision:** **Reject** non-atomic multi-step mutations and cascading hard deletes of financial history. Wrap every multi-row write in an atomic Drift `transaction(() async { ... })` with idempotency keys, and archive referenced categories/accounts instead of deleting history.
- **Confidence:** High
- **Proposed test:** T02 (forced write failure leaves zero partial rows; double-tap submit posts exactly once).

---

### F6 · Fragile transfer pairing via `second: 30` / `second: 31` timestamp hack
- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [tables.dart#L3463-L3474](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/database/tables.dart#L3463-L3474)
- **Line range:** 3463–3474 and [tables.dart#L7470-L7525](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/database/tables.dart#L7470-L7525)
- **Observed behaviour:** For `categoryFk == "0"` entries, `createOrUpdateTransaction()` forces `second: 30` on negative legs and `second: 31` on positive legs to preserve ordering. When finding the matching leg, `getCloselyRelatedBalanceCorrectionTransaction()` checks `pairedTransactionFk` first, then falls back to querying opposite-polarity `categoryFk == "0"` rows within `second - 1` to `second + 1`.
- **Inference:** Heuristic timestamp pairing is brittle (two unrelated transfers in the same second could collide, or DST/clock shifts could break the match) and fails to enforce double-entry conservation at the database level.
- **Proposed decision:** **Reject** timestamp-proximity pairing. **Adapt** by modeling an internal transfer as **one `Event`** containing **two equal and opposite `Posting` rows** written atomically in the same DB transaction.
- **Confidence:** High
- **Proposed test:** T04 (transfer ₹500 between bank and cash; verify both legs share one `eventId`, sum to 0, and editing/voiding affects both atomically).

---

### F7 · Inverted `paid` semantics for credit/debt & recurring row mutation
- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [tables.dart#L310-L315](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/database/tables.dart#L310-L315)
- **Line range:** 310–315; [upcomingTransactionsFunctions.dart#L297-L333](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/struct/upcomingTransactionsFunctions.dart#L297-L333), `#L387-L391`, `#L560-L565`
- **Observed behaviour:** For normal and recurring expenses, `paid: false` means unpaid/upcoming and `paid: true` means posted. For `TransactionSpecialType.credit` and `debt`, the code comment explicitly states `paid` is **inverted**: `true` initially (so it counts in totals) and flipped to `false` once collected/settled (so net becomes 0). Additionally, paying a recurring item mutates the scheduled row into a posted transaction and spawns the next row using deterministic key `$pk::predict::$n`.
- **Inference:** Overloading one boolean with opposite meanings across transaction types is error-prone for queries and reporting. Conflating scheduled occurrences with posted transactions makes it hard to preserve audit history or safely unpost. However, deterministic occurrence keys are genuinely useful for idempotency.
- **Proposed decision:** **Reject** inverted `paid` booleans and in-place mutation of scheduled rows. **Adapt** deterministic uniqueness (`UNIQUE(schedule_id, due_date)`) on a separate `Occurrence` table linked optionally to a posted `Event`.
- **Confidence:** High
- **Proposed test:** T07 (₹12,000 remaining budget, ₹3,000 scheduled bill due in cycle, 15 days remaining → daily allowance ₹600 both immediately before and after posting that bill on the same date because the reservation clears atomically).

---

### F8 · Category limits, subcategory rollups & non-additive caps
- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [spendingSummaryHelper.dart#L43-L116](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/struct/spendingSummaryHelper.dart#L43-L116)
- **Line range:** 43–116; [tables.dart#L5516-L5571](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/database/tables.dart#L5516-L5571); [categoryLimits.dart#L60-L135](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/widgets/categoryLimits.dart#L60-L135)
- **Observed behaviour:** `CategoryBudgetLimits` defines per-category limits independently of the overall `Budget.amount`, either as absolute amounts or percentages. In `watchTotalSpentInTimeRangeHelper()`, Cashew sums only main-category totals (`mainCategoryPk == null`) for `s.totalSpent` and subtracts subcategory totals from the parent when `showAllSubcategories == true`, preventing double counting.
- **Inference:** Independent category caps that constrain the same spending pool (rather than adding to the overall budget limit) and explicit anti-double-counting logic are strong reference behaviours.
- **Proposed decision:** **Adopt** independent per-category caps constraining the same monthly spending total, and explicit guards preventing rollup double counting.
- **Confidence:** High
- **Proposed test:** Configure ₹8,000 monthly budget with ₹3,000 Groceries cap and ₹2,000 Household cap; verify overall remaining is computed against ₹8,000 (not ₹13,000) and posting ₹2,450 split counts once toward total spending.

---

### F9 · Date, month-overflow & budget cycle boundary semantics
- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [functions.dart#L64-L68](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/functions.dart#L64-L68)
- **Line range:** 64–68 (`justDay`), [functions.dart#L575-L686](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/functions.dart#L575-L686) (`getBudgetDate`), and [upcomingTransactionsFunctions.dart#L39-L47](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/struct/upcomingTransactionsFunctions.dart#L39-L47)
- **Observed behaviour:**
  1. Both `justDay(monthOffset: ...)` and `createNewSubscriptionTransaction()` compute future dates using Dart's `DateTime(year, month + monthOffset, day)`. In Dart, `DateTime(2024, 2, 31)` silently overflows to `2024-03-02` instead of clamping to `2024-02-29`.
  2. `getBudgetDate()` walks forward or backward up to 10,000 loop iterations comparing `millisecondsSinceEpoch`. The backward loop checks `currentDate > start && currentDate <= end` (line 611–614), while the forward loop checks `currentDate >= start && currentDate <= end` (line 646–649).
  3. All timestamps are stored as local `DateTime` without an explicit IANA reporting timezone column.
- **Inference:** Anchor days 29–31 drift forward permanently on short months (Jan 31 → Mar 2), and boundary comparisons can misclassify exact midnight cycle-start timestamps or shift across timezone/DST changes.
- **Proposed decision:** **Reject** raw `DateTime(y, m + k, d)` stepping and `millisecondsSinceEpoch` inclusive comparisons. **Adapt** by storing `effective_local_date` (ISO date `YYYY-MM-DD`) plus UTC audit timestamp, using half-open `[start, end)` calendar-date intervals, and clamping anchors 29–31 to each month's last day while recomputing from the original anchor each month.
- **Confidence:** High
- **Proposed test:** T06 (cycle anchored on the 31st in a leap year starts Feb 29 for February and restores Mar 31 for March; exact boundary events at start/end fall into exactly one cycle).

---

### F10 · Lack of automated financial tests in repository
- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [widget_test.dart#L1-L29](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/test/widget_test.dart#L1-L29)
- **Line range:** 1–29
- **Observed behaviour:** `budget/test/` contains only the default Flutter counter widget smoke test (`pumpWidget` is commented out). No unit or integration tests exist for `tables.dart`, `upcomingTransactionsFunctions.dart`, `currencyFunctions.dart`, or `spendingSummaryHelper.dart`.
- **Inference:** Cashew's financial invariants are enforced informally by UI flows and manual verification rather than automated regression suites.
- **Proposed decision:** **Reject** relying on manual testing; Mindful Spend must ship pure-Dart domain tests and Drift in-memory DB tests covering T01–T07 before UI beta.
- **Confidence:** High
- **Proposed test:** Automated test suite executing T01–T07 on every CI run.

---

## 5. Sources Used

All references pinned to commit `9cfbe50c16d95429891d44faf5f2c77a3abdb93b` of `jameskokoska/Cashew`:
- `budget/lib/database/tables.dart` (7,667 lines; inspected lines 1–600, 3425–3610, 4875–5075, 5510–5610, 6025–6120, 6255–6830, 7450–7600)
- `budget/lib/pages/addTransactionPage.dart` (5,207 lines; inspected lines 470–665, 3435–3525)
- `budget/lib/struct/upcomingTransactionsFunctions.dart` (682 lines; inspected lines 1–600)
- `budget/lib/struct/spendingSummaryHelper.dart` (231 lines; full file)
- `budget/lib/struct/currencyFunctions.dart` (175 lines; full file)
- `budget/lib/functions.dart` (1,489 lines; inspected lines 60–240, 570–690)
- `budget/lib/widgets/categoryLimits.dart` (672 lines; inspected lines 1–160)
- `budget/lib/pages/billSplitter.dart` (1,790 lines; inspected lines 1–120 + full-file pattern search)
- `budget/test/widget_test.dart` (29 lines; full file)

---

## 6. Unresolved Questions & Evidence Gaps

1. **Runtime verification:** No Cashew APK or Flutter test runner was executed; all findings are static code observations.
2. **Firestore sync edge cases:** Only local SQLite behaviour was traced in depth; `syncClient.dart` and `shareBudget.dart` conflict-resolution logic were out of scope because Mindful Spend v1 is local-only.
3. **CSV import/export & balance recalculation:** `importCSV.dart` and `exportCSV.dart` were not audited in this thread (duplicate-handling design belongs to H3 / Actual Budget and later import planning).
4. **Partial loan settlement:** `openPayDebtCreditPopup()` converts a one-time debt/credit into an `ObjectiveType.loan` objective with two transactions (`upcomingTransactionsFunctions.dart#L430-L490`); Mindful Spend must decide whether personal debts/loans are deferred beyond v1.

---

## 7. Suggested Acceptance Criteria for Mindful Spend (Derived from H2)

- **Integer minor units only:** All persisted amounts, allocations, postings, limits, and balances are integers (paise for INR). Zero `REAL`/`double` columns in the ledger schema.
- **Native multi-category splits:** One `Event` owns 1+ `Allocation` rows (`sum(allocations) == abs(eventAmount)`). Category + optional subcategory nesting never replaces arbitrary split allocations.
- **Atomic double-entry & idempotency:** Internal transfers write two equal and opposite `Posting` rows under one `Event` inside a single SQLite transaction. Repeated taps or forced failures never produce duplicate or partial rows.
- **Explicit event kinds & clean paid state:** No magic `"0"` category IDs and no inverted `paid` booleans. Scheduled `Occurrence` rows stay distinct from posted `Event` rows, linked by `UNIQUE(schedule_id, due_date)`.
- **Safe archival:** Categories and accounts with posted history are archived, never hard-deleted with cascading transaction loss.
- **Clamped calendar cycles:** Budget and recurring cycles compute on local calendar dates (`YYYY-MM-DD`) using half-open `[start, end)` intervals and anchor-day clamping (29–31) without Dart `DateTime` month overflow.
- **Regression suite:** Pure-Dart and Drift DB tests pass T01–T07 automatically before beta release.
