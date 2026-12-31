# H3 · Actual Budget Financial Behaviour

- **Thread**: H3 · Actual Budget financial behaviour
- **Model**: Gemini Helium via Antigravity
- **Date**: 30 December 2026
- **Scope**: Financial behaviour, invariants, and domain rules of `actualbudget/actual` only. UI layout/styling is excluded except where business logic resides in a client component (`onDistributeRemainder` in `TransactionsTable.tsx`). No other competitors are evaluated.
- **Repository**: `https://github.com/actualbudget/actual`
- **Pinned Ref**: `master` @ commit `4a53775f8c89a9fc1e77ea94d1a5467213394d4e` (committed `2026-12-29T22:39:22Z`)

> [!NOTE]
> All source links below are pinned to commit `4a53775f8c89a9fc1e77ea94d1a5467213394d4e`. Where a line range references official documentation (`actualbudget.org`), the commit hash is marked unavailable. All prose is original; no implementation code or assets are copied.

---

## 1. Executive Summary

Actual Budget represents money as **integer minor units** (e.g., cents/paise) with **signed amounts** (outflows negative, inflows positive) and stores split transactions as a **parent row plus child rows** inside the same `transactions` table. Its strongest transferable ideas for Mindful Spend are:

1. **Integer minor-unit arithmetic and explicit split validation** (`recalculateSplit` computes parent − sum(children) and emits a structured mismatch error).
2. **Clear transfer boundary rules** (linked two-leg transfers with categories cleared when both accounts share the same budget scope, and split parents prohibited from being transfers).
3. **DST-safe local calendar date handling** (anchoring date math at local noon `12:00` to avoid midnight timezone shifts, and strict leap-year validation).
4. **Defensive import deduplication** (exact `imported_id` match before `±7 day` exact-amount fuzzy passes, with explicit tie-breaking and locked-record protection).

Conversely, **Actual’s envelope/zero-based spreadsheet engine** (`to-budget`, `buffered`, `last-month-overspent`, `leftover-pos`, CRDT tombstones) and its **permissive split save** (allowing mismatched splits to be persisted with an error flag rather than rejecting them transactionally) **do not transfer cleanly** to Mindful Spend’s simple, local-only monthly spending-cap model.

---

## 2. Detailed Findings

### F01 · Parent/Child Split Model & Reconciliation Validation

- **Repository**: `actualbudget/actual`
- **Commit/Ref**: `4a53775f8c89a9fc1e77ea94d1a5467213394d4e`
- **Permalink**: [packages/loot-core/src/shared/transactions.ts#L16-L115](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/shared/transactions.ts#L16-L115)
- **Line range**: L16–L115 (`num`, `SplitTransactionError`, `makeChild`, `makeEmptySplitSubtransactions`, `recalculateSplit`); L330–L368 (`splitTransaction`)
- **Observed behaviour**:
  - `makeChild` constructs child rows inheriting `account`, `date`, `cleared`, `reconciled`, and `starting_balance_flag` from the parent, defaulting `amount` to `0`, `is_child` to `true`, and `parent_id` to `parent.id`. `makeEmptySplitSubtransactions` seeds two children with `sort_order` `-1` and `-2`.
  - `splitTransaction` marks the parent `is_parent: true`, clears `payee` to `null` (so individual children can carry distinct payees), and sets `error` to `SplitTransactionError(0, trans)` unless the parent amount is `0`.
  - `recalculateSplit` sums `subtransactions` amounts (treating `null`/`undefined` as `0`) and computes `difference = num(parent.amount) - total`. When `total !== num(trans.amount)`, it attaches `{ type: 'SplitTransactionError', version: 1, difference }`; when balanced, `error` is `null`.
  - Notice `server/transactions/index.ts` clears `category = null` on any `is_parent` row during `batchUpdateTransactions` so the parent never double-counts in category reports.
  - Existing unit tests (`packages/loot-core/src/shared/transactions.test.ts`, L114–L170, L221–L250) verify splitting `5000` produces `error: { difference: 5000, type: 'SplitTransactionError', version: 1 }`; updating one child of a `2500` split (`2000` + `500`) to `2200` emits `difference: -200`.
- **Inference**: Actual treats split imbalance as a **soft, persisted validation state** rather than a hard database constraint. Because `recalculateSplit` runs in JS/TS and Actual uses a single-table parent+child representation, the UI can save an unbalanced split and ask the user to fix it later.
- **Proposed decision**: **Adapt**. Adopt integer minor-unit sum reconciliation (`parent - sum(children)`) and parent category clearing (even better: Mindful Spend’s normalized `Event` / `Posting` / `Allocation` schema separates bank movement from category lines entirely). **Reject** persisting unbalanced splits — Mindful Spend should display the live remainder while editing and **reject Save** atomically inside the DB transaction until the difference is exactly `0`.
- **Confidence**: High
- **Proposed test**: Attempt to save a ₹2,450 purchase with allocations `[160000, 65000, 19999]` (diff = `+1` paisa) and `[160000, 65000, 20001]` (diff = `-1` paisa); assert both are rejected with zero rows written. Save `[160000, 65000, 20000]` and assert 1 posting and 3 allocations.

---

### F02 · Remainder Distribution (Even & Proportional)

- **Repository**: `actualbudget/actual`
- **Commit/Ref**: `4a53775f8c89a9fc1e77ea94d1a5467213394d4e`
- **Permalink**: [packages/desktop-client/src/components/transactions/TransactionsTable.tsx#L3965-L4095](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/desktop-client/src/components/transactions/TransactionsTable.tsx#L3965-L4095)
- **Line range**: L3965–L4095 (`onDistributeRemainder`); corroborated by official docs: [Split Transactions](https://actualbudget.org/docs/transactions/split-transactions/) (commit unavailable).
- **Observed behaviour**:
  - `onDistributeRemainder` lives in the desktop client table component rather than `loot-core/src/shared/`.
  - First, it finds `emptyTransactions` (children where `amount === 0`). If none are empty **and** `siblingTotal === 0` (meaning children cancel out), it treats all siblings as `evenTransactions`.
  - **Even branch** (L4013–L4029): Computes `amountPerTransaction = Math.floor(remainingAmount / n)` and `remainingCents = remainingAmount - amountPerTransaction * n`. It then adds `+1` to the first `remainingCents` rows in array order.
    - *Signed example*: Splitting `-10000` (₹100.00 outflow) evenly across 3 empty rows: `Math.floor(-10000 / 3) = -3334`, `remainingCents = -10000 - (-10002) = +2`. First two rows receive `-3333`, third receives `-3334`. For `+10000`, `Math.floor(10000 / 3) = 3333`, `remainingCents = +1`, yielding `3334, 3333, 3333`.
  - **Proportional branch** (L4046–L4075): When all children are non-zero and `siblingTotal !== 0`, it computes `proportion = t.amount / siblingTotal`, sets each row to `Math.floor(proportion * remainingAmount) + t.amount`, recomputes `remainingCents = parentAmount - sum(amounts)`, and distributes `remainingCents` **round-robin** (`amountIndex = amountIndex % amounts.length`, `+1` if positive, `-1` if negative) starting from index `0`.
  - **Important finding**: Actual does **not** use the largest-remainder (Hamilton) method for proportional distribution; it uses `Math.floor` plus round-robin `±1` starting at index `0`.
- **Inference**: Round-robin `±1` guarantees exact sum equality (`sum === parentAmount`), and is fast/simple, though less mathematically fair on uneven fractional remainders than largest-remainder. Also, because the UI iterates `await onSave(...)` per child row, intermediate saves briefly violate the split sum in Actual.
- **Proposed decision**: **Adapt**.
  - For v1, ship manual editing plus **Assign remainder** (for a single row) and **Even split** (for empty rows), using **positive minor units** for Mindful Spend allocations so `₹100.00` over 3 rows consistently produces `3334, 3333, 3333` in stable row order (no sign-inversion surprise between `-3333/-3333/-3334` and `3334/3333/3333`).
  - If proportional distribution (e.g., allocating tax/discount) is added later, prefer the **largest-remainder method** with stable-order tie-breaking as proposed in `MINDFUL_SPEND_AUDIT.md`, rather than copying Actual’s round-robin loop. Commit all updated lines atomically in one transaction.
- **Confidence**: High
- **Proposed test**: Even split of `10000` paise across 3 rows yields `[3334, 3333, 3333]` deterministically regardless of save/reload. Proportional test with `[1000, 1000, 8000]` and remainder `100` (sum `10100`) yields exact total `10100` with documented remainder allocation.

---

### F03 · Refunds, Edits & Cascading Parent/Child Updates

- **Repository**: `actualbudget/actual`
- **Commit/Ref**: `4a53775f8c89a9fc1e77ea94d1a5467213394d4e`
- **Permalink**: [packages/loot-core/src/shared/transactions.ts#L256-L329](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/shared/transactions.ts#L256-L329)
- **Line range**: L256–L329 (`updateTransaction`); L389–L449 (`makeAsNonChildTransactions`)
- **Observed behaviour**:
  - **Refunds**: No dedicated `refund` entity, `original_event_id`, or refundable-cap validation was found in `shared/transactions.ts` or `server/budget/base.ts`. Refunds are recorded as **positive-amount** transactions assigned to the expense category; `SUM(t.amount)` in `budget/base.ts` nets them directly against negative purchases in the month of the refund’s date.
  - **Parent-to-child propagation**: When updating a split parent in `updateTransaction`, Actual remaps every child via `makeChild(parent, child)`, syncing `account`, `date`, `cleared`, `reconciled`, and `starting_balance_flag`. A child’s `payee` is updated **only if** it matched the parent’s previous `payee` (preserving custom per-child payees).
  - **Partial parent updates**: Passing `{ id, notes: 'updated note' }` preserves the parent’s `amount` and children without triggering a false `SplitTransactionError` (`transactions.test.ts`, L252–L278).
  - **Converting simple → split**: If a non-split receives `subtransactions`, Actual promotes it to `is_parent: true` and stamps children with the parent’s `account` and `date` (regression fix `#8207`, `transactions.test.ts`, L392–L426).
  - **Unsplitting**: `makeAsNonChildTransactions` promotes remaining single child back to a regular transaction or collapses a 1-child split back into the parent adopting the child’s category (`transactions.test.ts`, L369–L390).
- **Inference**: Actual relies on signed netting for refunds and lacks strict refund-to-purchase linkage. This works for flexible cash-flow budgets, but cannot prevent over-refunding a specific split line or distinguish a merchant refund from income without user discipline.
- **Proposed decision**: **Adapt**. Adopt parent-to-child cascading for shared metadata (`account`, `date`), preserving per-line overrides, and safe collapsing when editing a split down to one category. **Reject** unlinked positive-amount-only refunds for Mindful Spend’s refund flow — instead link refund events/allocations to original purchase lines and enforce `refunded <= original`. Still net refunds in the refund’s effective cycle (matching Actual’s date-based netting) and allow negative category totals to surface credits clearly.
- **Confidence**: High
- **Proposed test**: On a `65000`-paisa Household line with a linked `15000`-paisa refund, reject editing the original Household line below `15000` and reject a second refund of `50001` paise; accept `50000` paise once. Editing a receipt’s split between Groceries and Personal Care must leave the account posting unchanged.

---

### F04 · Deletion, Tombstones & Cascade Semantics

- **Repository**: `actualbudget/actual`
- **Commit/Ref**: `4a53775f8c89a9fc1e77ea94d1a5467213394d4e`
- **Permalink**: [packages/loot-core/src/server/db/index.ts#L272-L282](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/db/index.ts#L272-L282)
- **Line range**: `server/db/index.ts` L272–L282 (`delete_`), L926–L928 (`deleteTransaction`); `server/transactions/index.ts` L13–L23 (`idsWithChildren`), L53–L55, L94–L104; `shared/transactions.ts` L331–L355 (`deleteTransaction`)
- **Observed behaviour**:
  - `db.deleteTransaction` calls `delete_('transactions', id)`, which emits a CRDT sync message setting `tombstone = 1` rather than executing a SQL `DELETE`. All standard views/queries filter `tombstone = 0` (e.g., `v_transactions_internal_alive`).
  - `batchUpdateTransactions` expands any deleted parent ID using `idsWithChildren` so parent and all child rows are tombstoned together.
  - In the shared reducer (`shared/transactions.ts`), deleting a parent removes the whole split; deleting one child from a 2+ child split triggers `recalculateSplit` (creating a `SplitTransactionError` on the parent); deleting the sole remaining child clears `is_parent` and `error` on the parent (`transactions.test.ts`, L311–L330).
- **Inference**: Soft deletion via `tombstone` exists primarily to support CRDT multi-device synchronization and to remember deleted `imported_id` values so bank sync doesn’t re-import them.
- **Proposed decision**: **Adapt**. Adopt atomic parent+children deletion so no orphaned allocation rows can ever exist. For local-only Mindful Spend, **reject** CRDT-specific tombstone messaging; use explicit **void/reversal records or atomic soft-void with undo** for auditability, and archive referenced accounts/categories rather than deleting historical records.
- **Confidence**: High
- **Proposed test**: Voiding a 3-line split event atomically excludes all 3 allocations and the posting from balances and spending while preserving history visibility (or supporting full undo). Deleting/voiding a single child line cannot succeed unless the parent event total is reconciled in the same transaction.

---

### F05 · Transfers (On-Budget vs Off-Budget & Split Transfers)

- **Repository**: `actualbudget/actual`
- **Commit/Ref**: `4a53775f8c89a9fc1e77ea94d1a5467213394d4e`
- **Permalink**: [packages/loot-core/src/server/transactions/transfer.ts#L22-L172](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/transactions/transfer.ts#L22-L172)
- **Line range**: L22–L45 (`clearCategory`), L47–L92 (`addTransfer`), L94–L118 (`removeTransfer`), L120–L138 (`updateTransfer`), L155–L172 (`onUpdate`); corroborated by [Transfers docs](https://actualbudget.org/docs/transactions/transfers/) (commit unavailable).
- **Observed behaviour**:
  - Transfers are identified by a payee whose `transfer_acct` points to another account.
  - `addTransfer` creates a mirror transaction in `transferredAccount` with `amount: -transaction.amount`, linked bidirectionally via `transfer_id`.
  - **`clearCategory` rule**: If `fromOffBudget === toOffBudget` (both on-budget OR both off-budget), **both legs have `category` cleared to `null`**. If one account is on-budget and the other is off-budget, the category is retained because money crosses the budget boundary (e.g., transfer to a tracking/investment account counts as spending/income in the budget).
  - **Split constraint**: `addTransfer` returns `null` when `transaction.is_parent` is true, and `onUpdate` calls `removeTransfer` if a transfer is converted into a split parent (`transfer.test.ts`, L184–L231). Individual *child* lines *can* be transfers.
  - **Deletion safety**: When deleting one leg of a transfer, `removeTransfer` deletes the partner if it is a normal transaction, **unless** the partner is a split child (`is_child`) — in which case it only clears `transfer_id` and `payee` on the child so the partner’s split sum isn’t corrupted.
  - `server/transactions/index.ts` L84–L89 also enforces `category = null` on any transaction belonging to an `offbudget === 1` account.
- **Inference**: Actual’s budget-boundary rule is super clean and prevents double counting and phantom income. Keeping both legs synchronized via `updateTransfer` avoids drift when amounts or notes change.
- **Proposed decision**: **Adopt (with scope restriction)**. For Mindful Spend v1 (one tracked account set, no off-budget accounts), treat every transfer between owned accounts (bank→cash, savings transfer, credit card repayment) as **two equal and opposite linked postings with no category allocations** — excluded from both income and spending. Keep transfer creation out of split parents in v1; revisit the on-budget/off-budget boundary rule only if tracking/investment accounts are added later.
- **Confidence**: High
- **Proposed test**: Transfer ₹500 from Bank to Cash and repay ₹1,000 on a Credit Card; assert net owned balance is unchanged, spending = ₹0, income = ₹0, and editing or voiding either leg updates/voids both legs atomically.

---

### F06 · Budget Period Boundaries & DST-Safe Date Math

- **Repository**: `actualbudget/actual`
- **Commit/Ref**: `4a53775f8c89a9fc1e77ea94d1a5467213394d4e`
- **Permalink**: [packages/loot-core/src/shared/months.ts#L12-L115](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/shared/months.ts#L12-L115)
- **Line range**: `shared/months.ts` L12–L84 (`_parse` / `parseDate`), L97–L110 (`isValidYearMonthDay`), L266–L271 (`bounds`); `server/budget/base.ts` L110–L125 (`getSumAmountsByMonth`); `shared/months.test.ts` L53–L63.
- **Observed behaviour**:
  - Actual represents calendar dates as integer `yyyyMMdd` in SQLite (e.g., `20240229`) and months as `yyyy-MM` strings or `t.date / 100` integer division (`202402`).
  - `bounds(month)` returns inclusive integer bounds `{ start: yyyyMM01, end: yyyyMMdd }` for calendar months only; Actual does **not** natively implement custom cycle anchors (like 25th–24th).
  - `_parse` deliberately constructs JS `Date` objects at **hour `12` (noon)** local time so DST shifts at midnight cannot accidentally push a date to the previous/next day.
  - `isValidYearMonthDay` validates day bounds against actual days in month (`2024-02-29` true, `2023-02-29` false, `2024-04-31` false — tested in `months.test.ts` L53–L63).
- **Inference**: Noon-anchored local calendar math eliminates a whole class of off-by-one DST bugs, and integer `yyyyMMdd` keys avoid timestamp timezone drift. However, calendar-month `t.date / 100` cannot support custom salary-day cycle anchors without refactoring.
- **Proposed decision**: **Adapt**. Adopt local calendar-date storage (ISO `yyyy-MM-dd` or integer `yyyyMMdd`) strictly separated from UTC audit timestamps, and validate leap years strictly. **Do not** copy `t.date / 100` month bucketing — Mindful Spend requires half-open `[startDate, endDate)` intervals supporting custom cycle anchors (e.g., 25th–24th, clamping 29–31 to the month’s final day and restoring the original anchor next month).
- **Confidence**: High
- **Proposed test**: Anchor = `31` in leap year `2024`: verify cycle starts `2024-01-31` → `2024-02-29` (exclusive), next cycle `2024-02-29` → `2024-03-31` (exclusive). Verify dates near DST transitions do not shift days.

---

### F07 · Budget Calculation, Rollover & Carryover (Envelope vs Tracking)

- **Repository**: `actualbudget/actual`
- **Commit/Ref**: `4a53775f8c89a9fc1e77ea94d1a5467213394d4e`
- **Permalink**: [packages/loot-core/src/server/budget/envelope.ts#L31-L215](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/budget/envelope.ts#L31-L215)
- **Line range**: `envelope.ts` L31–L70 (`leftover`, `leftover-pos`), L98–L215 (`from-last-month`, `available-funds`, `last-month-overspent`, `buffered-auto`, `buffered-selected`, `to-budget`); `tracking.ts` L10–L62 (`leftover`, `spent-with-carryover`), L126–L142 (`total-saved`, `real-saved`).
- **Observed behaviour**:
  - **Envelope (zero-based) mode** (`envelope.ts`):
    - Category `leftover = budgeted + spent + (prevCarryover ? prevLeftover : prevLeftoverPos)`, where `leftover-pos = max(0, leftover)`. Positive balances roll over by default; negative overspending resets to `0` in the category unless `carryover` is explicitly enabled, in which case the deficit rolls forward in the category.
    - Uncarried overspending instead reduces next month’s `to-budget` pool via `last-month-overspent` (`sum(min(0, prevLeftover))` for non-carryover categories).
    - `to-budget = (total-income + from-last-month) + last-month-overspent + (-total-budgeted) - buffered-selected`.
  - **Tracking mode** (`tracking.ts`):
    - Category `leftover` does **not** clamp negatives via `leftover-pos`; when `prevCarryover` is false, carryover is `0`.
    - Summary tracks `total-saved = total-budget-income - total-budgeted` and `real-saved = total-income - (-total-spent)`.
  - Both modes execute inside a reactive in-memory spreadsheet graph backed by `v_transactions_internal_alive` filtered to `a.offbudget = 0`.
- **Inference**: Envelope mode introduces significant conceptual machinery (`to-budget`, income holding/`buffered`, automatic positive rollover, overspent penalty pool) that exists specifically to enforce "give every dollar a job."
- **Proposed decision**: **Reject envelope machinery; Adapt simple cap math**. For Mindful Spend’s monthly spending-cap model, remaining budget is simply `limit + applicableCarry - netSpend` with `carry` defaulting to `0` (preserving negative overspent values explicitly). Do not adopt `to-budget`, `buffered`, `leftover-pos`, or Actual’s spreadsheet engine. If optional category rollover is added in a later release, follow `tracking.ts`’s explicit per-category opt-in rather than envelope’s implicit positive rollover.
- **Confidence**: High
- **Proposed test**: With ₹8,000 budget, ₹0 carry, and ₹2,450 spend, remaining = ₹5,550. With ₹9,000 spend, remaining = `-₹1,000` (not clamped to `0`). With carry disabled, next month starts at full limit regardless of prior surplus or deficit.

---

### F08 · Account Reconciliation & Locked Records

- **Repository**: `actualbudget/actual`
- **Commit/Ref**: `4a53775f8c89a9fc1e77ea94d1a5467213394d4e`
- **Permalink**: [packages/loot-core/src/server/accounts/sync.ts#L700-L710](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/accounts/sync.ts#L700-L710)
- **Line range**: `sync.ts` L695–L715 (skip locked `reconciled` matches), L755–L790 (propagate `cleared` / `date` between split parent and children); `shared/transactions.test.ts` L332–L357 (unlocking a reconciled split propagates to children); `server/accounts/app.ts` L98–L125 (`last_reconciled`), L606–L615 (`starting_balance_flag`).
- **Observed behaviour**:
  - Accounts record a `starting_balance_flag: true` transaction once on creation (never mutating a stored running balance field blindly).
  - Transactions carry `cleared` (pending vs posted) and `reconciled` (locked after statement check) booleans.
  - During import reconciliation (`sync.ts`), if a matched transaction has `reconciled === true`, Actual **skips updating it** and marks it `ignored` in preview.
  - When all children of a split become `cleared` via import, `getSplitParentsToClear` marks the parent `cleared` too (`sync.test.ts` L1030–L1065). Conversely, unlocking a reconciled split parent propagates `reconciled: false` to all children (`transactions.test.ts` L332–L357).
- **Inference**: Treating opening balance as a regular event and locking reconciled transactions protects historical statements from silent drift.
- **Proposed decision**: **Adopt opening-balance-as-event; Defer `cleared`/`reconciled` lock workflow**. Mindful Spend should record opening balances as a single balance event (excluded from income/spending). Statement-reconciliation locks (`cleared`/`reconciled`) can be deferred until bank/CSV import ships, because manual offline entries are already posted by default.
- **Confidence**: High
- **Proposed test**: Account opened with ₹10,000 creates 1 opening event (`balance = ₹10,000`, `income = ₹0`, `spending = ₹0`). Balance adjustment/correction events remain visible in history but excluded from consumption and income.

---

### F09 · Duplicate Handling & Import Reconciliation

- **Repository**: `actualbudget/actual`
- **Commit/Ref**: `4a53775f8c89a9fc1e77ea94d1a5467213394d4e`
- **Permalink**: [packages/loot-core/src/server/accounts/sync.ts#L895-L1130](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/accounts/sync.ts#L895-L1130)
- **Line range**: `sync.ts` L895–L911 (`compareFuzzyMatchCandidates`), L913–L1130 (`matchTransactions`); `server/transactions/merge.ts` L13–L222 (`mergeTransactions`, `determineKeepDrop`); corroborated by [Importing docs](https://actualbudget.org/docs/transactions/importing/) (commit unavailable).
- **Observed behaviour**:
  - `matchTransactions` runs a **3-pass deduplication pipeline** (highest fidelity first so a low-fidelity match never steals a target from a higher-fidelity match):
    1. **Exact `imported_id` match** on the same `account`. If `reimportDeleted` is `false`, queries `v_transactions_internal` (including tombstoned rows) so previously deleted transactions are recognized and skipped rather than re-imported (`sync.test.ts` L256–L340).
    2. **Fuzzy pass 1 (same amount + `±7 days` + matching `payee`)**. When `strictIdChecking` is `true` (default for file imports), candidates where *both* existing and incoming rows have *different* non-null `imported_id` values are excluded (`(imported_id IS NULL OR ? IS NULL)` — preventing distinct bank IDs from collapsing, `sync.test.ts` L702–L757). Candidates are sorted by absolute date distance, breaking ties in favour of rows *without* an existing `imported_id` (`compareFuzzyMatchCandidates`).
    3. **Fuzzy pass 2 (same amount + `±7 days`, any payee)**, skipping children of an exactly matched split parent (`!exactMatchedParentIds.has(row.parent_id)`).
  - Non-preview mode supports merging two existing transactions (`merge.ts`): `determineKeepDrop` prefers (1) bank-synced (`imported_id`), (2) file-imported (`imported_payee`), (3) earlier date. Merging transfers preserves links and clears categories if the resulting transfer is on-budget.
- **Inference**: Multi-pass matching with `imported_id` precedence, `±7 day` window, and `reimportDeleted` protection is battle-tested and prevents the two classic import bugs: duplicate entries on re-import, and silently merging two distinct same-amount purchases that have different bank IDs.
- **Proposed decision**: **Adopt when CSV/file import ships (defer from v1 core)**. In v1, enforce **idempotency keys** on manual form submit to prevent double-tap duplicate entries. When CSV import is added later, adopt Actual’s exact-ID → `±7 day` fuzzy+payee → `±7 day` fuzzy pipeline, `strictIdChecking`, and **mandatory import preview** letting the user review potential matches.
- **Confidence**: High
- **Proposed test**: (v1) Double-tapping Save with the same idempotency key posts exactly 1 event. (Future CSV import) Re-importing the same file with identical `imported_id` matches 100% and adds 0 duplicates; two distinct purchases with identical amount on the same day and *different* `imported_id` values are both imported when `strictIdChecking` is enabled.

---

## 3. Transferability Matrix: Simple Spending-Cap vs Envelope Budgeting

| Actual Budget Mechanism | Depends on Envelope / Zero-Based? | Mindful Spend Decision | Rationale |
|---|---|---|---|
| Integer minor-unit amounts (`amount: integer`) | No | **Adopt** | Eliminates floating-point drift (₹10.50 → `1050` paise). |
| Split reconciliation (`parent - sum(children)`) | No | **Adapt** | Reject unbalanced splits atomically on Save instead of persisting error flags. |
| Parent category cleared (`category = null`) | No | **Adopt** | Prevents double-counting receipt total alongside category lines. |
| Even remainder distribution (`Math.floor` + `+1`) | No | **Adapt** | Apply on positive allocation values (`3334, 3333, 3333`). |
| Proportional remainder distribution (round-robin) | No | **Adapt (later)** | Prefer largest-remainder (Hamilton) with stable tie-breaking. |
| Linked two-leg transfers, cleared category | No (same-scope) | **Adopt** | Excludes internal moves & card repayments from spending/income. |
| Split parent disallowed as transfer | No | **Adopt** | Keeps transfer legs unambiguous; revisit only for split-with-transfer later. |
| On-budget vs off-budget boundary rule | Partially | **Defer** | Needed only if Mindful Spend adds excluded/investment accounts. |
| Noon-anchored local calendar dates & leap checks | No | **Adopt** | Prevents DST off-by-one shifts; pair with half-open custom cycle intervals. |
| `t.date / 100` calendar-month bucketing | No | **Reject** | Does not support custom cycle anchors (e.g., 25th–24th). |
| `leftover-pos`, `last-month-overspent`, `to-budget`, `buffered` | **Yes** | **Reject** | Envelope/zero-based constructs unrelated to a simple spending cap. |
| Reactive spreadsheet graph (`server/sheet`) | **Yes** | **Reject** | Unnecessary complexity; simple SQLite aggregates suffice. |
| Opening balance as event (`starting_balance_flag`) | No | **Adopt** | Keeps balance derived purely from posted movements. |
| CRDT `tombstone = 1` soft deletes | Yes (sync) | **Adapt** | Use atomic void/reversal + undo locally; no CRDT layer needed. |
| `reconciled` lock & `cleared` status | No | **Defer** | Useful once CSV/bank import exists; overkill for manual v1. |
| Multi-pass `imported_id` + `±7d` fuzzy dedup | No | **Adopt (import)** | Use preview + stable IDs when CSV import ships; idempotency keys in v1. |

---

## 4. Sources Used

1. [packages/loot-core/src/shared/transactions.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/shared/transactions.ts) — split creation, `recalculateSplit`, `updateTransaction`, `deleteTransaction`, `makeAsNonChildTransactions`.
2. [packages/loot-core/src/shared/transactions.test.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/shared/transactions.test.ts) — unit tests for splits, partial updates, `#8207`, reconciled unlock, unsplitting.
3. [packages/desktop-client/src/components/transactions/TransactionsTable.tsx](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/desktop-client/src/components/transactions/TransactionsTable.tsx#L3965-L4095) — `onDistributeRemainder` (even & proportional algorithms).
4. [packages/loot-core/src/server/transactions/index.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/transactions/index.ts) — `batchUpdateTransactions`, `idsWithChildren`, off-budget/parent category clearing.
5. [packages/loot-core/src/server/transactions/transfer.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/transactions/transfer.ts) & [transfer.test.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/transactions/transfer.test.ts) — transfer lifecycle, `clearCategory`, split transfers.
6. [packages/loot-core/src/server/transactions/merge.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/transactions/merge.ts) — `mergeTransactions`, `determineKeepDrop`.
7. [packages/loot-core/src/server/accounts/sync.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/accounts/sync.ts) & [sync.test.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/accounts/sync.test.ts) — `matchTransactions`, `compareFuzzyMatchCandidates`, `reimportDeleted`, `strictIdChecking`, locked `reconciled` skip.
8. [packages/loot-core/src/server/budget/base.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/budget/base.ts), [envelope.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/budget/envelope.ts), [tracking.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/budget/tracking.ts) — `sum-amount` SQL, envelope vs tracking rollover formulas.
9. [packages/loot-core/src/shared/months.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/shared/months.ts) & [months.test.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/shared/months.test.ts) — noon local date parsing, `bounds`, leap-year validation.
10. [packages/loot-core/src/server/db/index.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/db/index.ts) & [server/sql/init.sql](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/sql/init.sql) — `delete_` tombstone semantics, base `transactions` schema.
11. [packages/loot-core/src/server/accounts/app.ts](https://github.com/actualbudget/actual/blob/4a53775f8c89a9fc1e77ea94d1a5467213394d4e/packages/loot-core/src/server/accounts/app.ts) — `starting_balance_flag`, `last_reconciled`.
12. Official Actual Budget documentation (commit unavailable): [Split Transactions](https://actualbudget.org/docs/transactions/split-transactions/), [Transfers](https://actualbudget.org/docs/transactions/transfers/), [Importing](https://actualbudget.org/docs/transactions/importing/).

---

## 5. Unresolved Questions

1. **Exact SQL definition of `v_transactions_internal_alive`**: Confirmed it excludes tombstoned rows and is queried with `a.offbudget = 0` in `budget/base.ts`, but the exact migration file defining the view was not downloaded in this run.
2. **Proportional split policy for Mindful Spend**: Actual uses `Math.floor` + round-robin `±1`; `MINDFUL_SPEND_AUDIT.md` proposes largest-remainder (Hamilton). Confirm which tie-breaking rule H7/final `FINANCIAL_LOGIC.md` locks in before shipping proportional distribution.
3. **Future off-budget/tracking accounts**: If Sumit decides to track investment or excluded accounts later, decide whether transfers crossing that boundary should require a category (matching Actual’s `fromOffBudget !== toOffBudget` rule).
4. **CSV import `reimportDeleted` default**: Actual defaults `reimportDeleted` to `true` (rematches deleted rows); decide whether Mindful Spend’s future CSV importer should skip voided rows or re-offer them in preview.
5. **Account reconciliation lock**: Confirm whether v1 stays purely manual/unlocked (no `cleared`/`reconciled` toggle) until statement/CSV import is prioritized.

---

## 6. Suggested Acceptance Criteria

- [ ] Every material finding (F01–F09) links to a commit-pinned `actualbudget/actual` permalink (`4a53775f8c89a9fc1e77ea94d1a5467213394d4e`) and exact line range (official docs marked commit-unavailable).
- [ ] Split validation clearly distinguishes Actual’s persisted `SplitTransactionError` from Mindful Spend’s hard atomic rejection on save.
- [ ] Remainder distribution accurately documents Actual’s actual code (`Math.floor` + round-robin `±1` in `TransactionsTable.tsx`), including signed even-split arithmetic, without misstating it as largest-remainder.
- [ ] Transfer rules separate same-scope internal transfers (adopted for v1) from cross-boundary on/off-budget transfers (deferred).
- [ ] Envelope-specific formulas (`to-budget`, `buffered`, `leftover-pos`, `last-month-overspent`) are explicitly separated from Mindful Spend’s simple monthly spending-cap formula.
- [ ] Proposed tests align with `MINDFUL_SPEND_AUDIT.md` regression scenarios (T01–T06, idempotency, linked refund caps, leap-year anchor clamping).
- [ ] No app code, packages, or other workspace files were modified.
