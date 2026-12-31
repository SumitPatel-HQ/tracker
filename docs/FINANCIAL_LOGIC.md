# FINANCIAL_LOGIC.md — Authoritative Canonical Formulas

> [!IMPORTANT]
> **Single source of truth.** Every other document (`PRD.md`, `SRD.md`, `DATABASE.md`, `TESTING.md`) links here for financial formulas. **Never duplicate divergent formulas elsewhere.**
>
> All examples below use **INR paise** (`₹1.00 = 100` paise; exact 64-bit integers). Status of all worked examples: **paper-verified (reconciled in [`audit/07-reconciliation.md`](audit/07-reconciliation.md)); automated tests not yet executed.**
>
> **Scope separation (2026-12-31):** V1.0 implements **`RULE-001`–`RULE-005`, `RULE-007`–`RULE-009`, `RULE-011` (Income core), and `RULE-012` (Chart core)**. Linked refunds (`RULE-006`), daily allowance & scheduled bills (`RULE-010`), Hamilton proportional splits (`RULE-003` V1.5), and savings rate / comparisons (`RULE-011` V1.5) are clearly separated in **§2 (Future Rules — V1.5)**.

---

## 1. V1.0 Core MVP Rules (Implement Now)

### `RULE-001` · Integer Minor Units & Decimal Parsing
- Parse user decimal strings directly into integer minor units using integer arithmetic (never `double.parse(s) * 100`).
- Reject input with more decimal digits than `ledger.minor_unit_scale` (e.g., `₹10.505` rejected when scale = `2`).
- `₹10.50` → `1050` paise. Convert to `double` strictly for presentation/chart rendering.

### `RULE-002` · Single & Split Posting Reconciliation (Mandatory V1.0)
- Every `purchase` and `income` event uses `Allocation` rows (even a single-category entry has `1` allocation).
- Hard invariant (UI **and** DB transaction):
  $$\sum_{i=1}^{n} \text{allocation}_i.\text{amount\_minor} = |\text{posting}.\text{amount\_minor}|$$
- `diff = abs(posting.amount_minor) - sum(allocations)`. If `diff != 0`, **reject Save** (no soft error persistence).
- **Double-count guard:** Account balances sum `Posting` rows **only**. Spending/Income reports sum `Allocation` rows **only**. Never sum `Event + Allocation`.

### `RULE-003` (V1.0 Subset) · Even Split & Assign Remainder
- **V1.0 (`Split evenly`):** On **positive** minor units, for target $T$ and $n$ rows:
  - `base = T ~/ n` (integer floor division)
  - `rem = T % n`
  - Add `+1` to the first `rem` rows in stable `sort_order`.
  - *Example (`T03`):* `10000` paise over 3 rows → **`[3334, 3333, 3333]`**.
  - **Zero-row boundary (`T < n`, e.g., `2` paise across `3` rows → `[1, 1, 0]`):** Because `allocations.amount_minor > 0` is enforced in DB, UI must **reject Save** (or offer one-tap *"Remove ₹0.00 rows"*) until every persisted split row is `>= 1` paisa.
- **V1.0 (`Assign remainder`):** Assigns remaining positive `diff` to one selected row.
- *(Proportional tax/discount distribution is **deferred to V1.5 `F-021`** — do not implement in V1.0.)*

### `RULE-004` · Account Balance & Opening Amounts
- For account $a$:
  $$\text{Balance}(a) = \sum_{\substack{p \in \text{postings}(a) \\ \text{status}=\text{'posted'}}} p.\text{amount\_minor}$$
- Opening balances are recorded once as `event.kind = 'opening'` (excluded from Income and Spending).
- Balance corrections use `event.kind = 'correction'` (owned by `F-004`/`FR-004`; visible in History, excluded from Income and Spending).
- **Archived accounts:** Non-zero balances of archived accounts **remain included** in total owned balance so archiving never hides real money.

### `RULE-005` · Internal Transfers
- Stored as **1 `Event` (`kind = 'transfer'`) + 2 `Posting` rows** where $p_1 + p_2 = 0$ and `0` `Allocation` rows.
- Covers: bank ↔ cash withdrawals/deposits and bank ↔ bank / savings transfers. *(Credit card repayments activate if `credit_card` is enabled per `OD-11`.)*
- **Owned balance net delta:** $0$. **Spending impact:** $0$. **Income impact:** $0$.
- Partial deletion of a single transfer leg is **forbidden**.

### `RULE-007` · Atomic Void & Undo
- Voiding marks `event.status = 'voided'` and sets `voided_at_utc` atomically inside a transaction. All postings/allocations of that event are excluded from balances and reports while preserving instant Undo recovery.

### `RULE-008` · Budget Cycle Anchor Clamping (Half-Open Intervals)
- Cycles use local calendar dates (`YYYY-MM-DD`) in **half-open** intervals `[start_date, end_date)`.
- For original `cycle_anchor_day` $A \in [1, 31]$, month $M$'s start day is $\min(A, \text{daysInMonth}(M))$.
- **Always recompute from original anchor $A$**, never from the previous clamped date.
- Avoid converting calendar dates to fixed 24-hour epoch offsets (prevents DST drift).

### `RULE-009` · Total Spending, Budget Remaining, Caps & Percentage Rounding
- **V1.0 Spending** in cycle $C$:
  $$\text{Spend}(C) = \sum_{\text{purchase alloc in } C} a$$
- **V1.0 Budget Remaining:** `remaining = total_limit - spend` *(no `carry_minor` rollover in V1.0 — deferred to `F-023`)*. Negative remaining is preserved and displayed as overspent.
- **Category caps** constrain the **same spending pool** as `total_limit` — **never add caps to `total_limit`** (`E07`).
- **Utilization `%` (half-up integer rounding):**
  - If `limit == 0`: **no percentage displayed** (avoid division by zero).
  - Else: `pct = (max(0, spent) * 100 + limit ~/ 2) ~/ limit`.
  - Examples: `47.50% → 48%`, `56.25% → 56%`, `94.83% → 95%`.
- **Simple status bands** (provisional default `T = 80%`, pending `OD-03`):
  - If `limit == 0`: **no `%` and no alert band** (display `No Limit Set`).
  - Else evaluate **exact integer minor units** (NOT the half-up rounded display `%`, so `₹7,999.50 / ₹8,000.00` shows `100%` rounded but remains `Nearing Limit` until actually overspent):
    - `spent >= limit` → **`Over Budget`**
    - `spent * 100 >= limit * T` → **`Nearing Limit`**
    - else → **`On Track`**
- Uncategorized spending stays visible in the built-in `Uncategorized` bucket.

### `RULE-011` (V1.0 Core) · Income Invariant
- `Income` sums `Allocation` rows of `event.kind == 'income'` **only** (excludes transfers, opening, corrections).
- **Income posting-to-allocation invariant:** Every `income` event requires `>= 1` allocation with `sum(allocations.amount_minor) == abs(posting.amount_minor)` (identical exact-sum rule as `RULE-002`).

### `RULE-012` (V1.0 Core) · Chart Projection Reconciliation (`fl_chart`)
- **Line Chart:** Daily spending in local date order; elapsed days without activity = `0`; future days omitted. Flat positive series adds `+25%` headroom (`[0, max(100, flat * 1.25)]`).
- **Pie Chart:** Strictly positive category values (`> 0`). Small slices group into `Other`. Show empty ring state when zero positive category slices exist. Sum of slices equals total cycle spending (`sum(slices) == Spend(C)`).

---

## 2. Future Rules — V1.5 (Do NOT Implement in V1.0)

### `RULE-003` (V1.5 Extension — `F-021`, pending `OD-07`) · Proportional Split (Hamilton)
- Distribute tax/discount across existing split lines using **Hamilton (largest-remainder)** with stable `sort_order` tie-breaking — explicitly **reject** Actual Budget's round-robin `±1` loop.

### `RULE-006` (V1.5 — `F-009`) · Linked Refunds & Cross-Cycle Negative Credits
- Adds `event.kind = 'refund'`, `events.original_event_id`, and `allocations.original_allocation_id` in DB migration `v2`.
- Hard cap per line: `sum(posted refunds for L) <= L.amount_minor`.
- Editing original purchase line below active refunded sum is rejected atomically (`E03`).
- Refunds never count as Income; cross-cycle refunds net in the refund's cycle (`E05`) and introduce `Credits` rows in `PieChart` (`positiveSubtotal - creditsTotal == netTotal`).
- *Note:* V1.0 simple refund handling awaits **`OD-10`**.

### `RULE-009` (V1.5 Extension — `F-023`) · Optional Per-Category Rollover
- Adds `carry_minor` (`DEFAULT 0`) to `budget_cycles`: `remaining = total_limit + carry - net_spend`.

### `RULE-010` (V1.5 — `F-015`) · Daily Safe-to-Spend Allowance & Scheduled Bills
- Adds `schedules` and `occurrences` tables in DB migration `v2`.
- Formula: `DailyAllowance = max(0, remaining - unpaid) ~/ daysLeft` (floored to integer minor units).
- Atomic post/edit/void/Undo lifecycle linking `occurrence.posted_event_id = event.id` (`T07`).

### `RULE-011` (V1.5 Extension — `F-028`) · Savings Rate & Period Comparisons
- Savings rate: `(income - net_spend) / income` (hide `%` when `income <= 0`).
- Equal-elapsed-period comparison compares `[start, start + elapsed)` vs `[prevStart, prevStart + elapsed)`.

---

## 3. Worked Verification Examples — V1.0 (Paper-Verified)

### `T01` (V1.0 Core) · ₹2,450 Split Receipt
Opening Bank `1,000,000` (`₹10,000.00`), Limit `800,000` (`₹8,000.00`):
- **After purchase** `[160000, 65000, 20000]` (`Groceries ₹1,600`, `Household ₹650`, `Personal Care ₹200`):
  - Bank `755,000` (`₹7,550.00`), Events `1` (plus opening), Spend `245,000` (`₹2,450.00`), Remaining `555,000` (`₹5,550.00`), Income `0`.
- *(V1.5 linked refund continuation `₹150` against Household → Bank `₹7,700.00`, Net Spend `₹2,300.00`, Remaining `₹5,700.00` — retained as `T01-R` for V1.5 `F-009`.)*

### `T03` · ₹100 Even Split Across 3 Lines
`10000 ~/ 3 = 3333`, `10000 % 3 = 1` → **`[3334, 3333, 3333]`** (`₹33.34 + ₹33.33 + ₹33.33 = ₹100.00`).

### `T04` · Internal Transfer (`₹500` Bank → Cash)
- `1` Event (`transfer`) + `2` Postings (`-50000`, `+50000`) + `0` Allocations.
- Owned balance unchanged; Spend `0`; Income `0`.

### `T06` · Leap-Year Anchor Clamping (Anchor = `31`, Year `2024`)
`[2024-01-31, 2024-02-29)` (29d) → `[2024-02-29, 2024-03-31)` (31d) → `[2024-03-31, 2024-04-30)` (30d) → `[2024-04-30, 2024-05-31)` (31d).
*(Non-leap 2025: `[2025-01-31, 2025-02-28)` → `[2025-02-28, 2025-03-31)`.)*

### Combined V1.0 Trace (Opening → Split Purchase → Transfer)

| Step | Action | Bank (₹) | Cash (₹) | Owned (₹) | Spend (₹) | Remaining (₹) | Income (₹) |
|---|---|---:|---:|---:|---:|---:|---:|
| **0** | Opening | `10,000.00` | `0.00` | `10,000.00` | `0.00` | `8,000.00` | `0.00` |
| **A** | Split purchase `₹2,450` | `7,550.00` | `0.00` | `7,550.00` | `2,450.00` | `5,550.00` | `0.00` |
| **B** | Transfer `₹500` Bank → Cash | `7,050.00` | `500.00` | `7,550.00` | `2,450.00` | `5,550.00` | `0.00` |

*Pie Chart after Step B:* Groceries `65.31%` (`160000`), Household `26.53%` (`65000`), Personal Care `8.16%` (`20000`), Total `₹2,450.00` (`245000` paise). Exact reconciliation.
