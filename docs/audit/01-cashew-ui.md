# H1 · Cashew Interaction Design Audit

- **Thread:** H1 · Cashew interaction design
- **Model:** Gemini Helium (via Antigravity)
- **Date:** 2026-12-30
- **Scope:** UI and interaction design of `jameskokoska/Cashew` ONLY, compared against the supplied Sage & Amber Mindful Spend screens (`dashboard.png`, `quick add.png`, `history.png`, `screen.png`, `insight.png`, `aetting.png`) and `deisgn_insop/DESIGN.md`.
- **Target commit:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b` (`main`)
- **Evidence boundary:** Static source-code inspection of pinned GitHub files and visual inspection of the six PNG mockups in `deisgn_insop/`. **No live usability test, emulator run, or device execution was performed.** Tap counts below are traced from code paths and UI states, not measured from human sessions.

---

## 1. Executive Summary

Cashew is a mature, power-user-friendly personal finance UI built around modal bottom sheets, progressive entry validation, customizable navigation, and deep drill-down charts. However, several of its patterns conflict with Mindful Spend’s calm, low-cognitive-load design and strict accounting guarantees:

1. **Entry flow (Adapt):** Cashew’s optional guided sequence (`SelectTitle` → `selectCategorySequence` → `selectAmountPopup` → auto-save) is fast for repeat title-driven entry, but chaining up to four sheets creates unnecessary modal depth and auto-pops twice on completion. Mindful Spend should keep amount, account, category, and an explicit Save button inside **one** expandable Quick Add sheet (fixing the missing Save button and overlapping `+` seen in `quick add.png`), while adopting Cashew’s progressive CTA label (`Select category` → `Enter amount` → `Save`), re-entrancy lock (`lockAddTransaction`), and draft-preserving picker return.
2. **Account & category pickers (Adapt):** Inline account chips with an overflow sheet trigger (`> 3` wallets) keep common cases fast. Cashew’s `selectCategorySequence` separates main category and subcategory into two sequential sheets, whereas inline `SelectSubcategoryChips` reduces modal hops. Mindful Spend should use a compact single-category grid with inline chips/overflow, and launch a separate **multi-category Split Editor** only on demand (Cashew’s `billSplitter.dart` is a *social* bill splitter among people, not a multi-category receipt splitter).
3. **Mistake recovery (Adapt / Reject):** Cashew protects drafts with `WillPopScope` discard confirmation and detects closely related transfer legs on edit/delete. However, its delete confirmation has **no Undo** on the snackbar and lets users choose `"only-current"` on a linked transfer—which can orphan the opposite leg. Mindful Spend must reject partial transfer deletion and provide atomic void + Undo snackbar.
4. **Navigation structure (Adapt / Adopt):** Cashew hides its floating `+` on Settings/utility pages (`[0, 1, 2, 14].contains(currentPage)`), confirming our audit decision to remove the duplicate `+` from `quick add.png` and `aetting.png`. Its 4-tab bar defaults to Home / Transactions / Budgets / More, placing Insights (`WalletDetailsPage`) inside `pagesExtended`. For Mindful Spend, we keep the supplied 4-tab capsule (**Home · Budget · Insights · History**) with a separate One UI-inspired `+` action and avatar-based tools/settings access.
5. **Budget detail & reporting (Adapt):** Cashew links pie-chart taps to category-row highlighting and supports toggling cumulative vs. per-period spending totals. It also exposes rich transaction search/filter sheets. Mindful Spend should adopt bidirectional chart↔list filtering and clear per-period/cumulative labels, while avoiding Cashew’s deep popup stacking.

---

## 2. Source Register (Commit-Pinned)

All source observations come from `jameskokoska/Cashew` at commit `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`:

| File | Permalink | Primary Areas Inspected |
|---|---|---|
| `budget/lib/pages/addTransactionPage.dart` | [addTransactionPage.dart](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart) | Entry flow, submit lock, wallet/category/subcategory pickers, discard/delete recovery |
| `budget/lib/widgets/selectAmount.dart` | [selectAmount.dart](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/widgets/selectAmount.dart) | Amount keypad, currency icon, decimal separator handling |
| `budget/lib/widgets/selectCategory.dart` | [selectCategory.dart](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/widgets/selectCategory.dart) | Category grid/list, `skipIfSet`, drag-to-reorder |
| `budget/lib/pages/billSplitter.dart` | [billSplitter.dart](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/billSplitter.dart) | Confirmation that bill splitter is person-based, not category-split |
| `budget/lib/pages/budgetPage.dart` | [budgetPage.dart](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/budgetPage.dart) | Budget detail, pie-chart↔category sync, subcategory toggle, past budgets |
| `budget/lib/pages/walletDetailsPage.dart` | [walletDetailsPage.dart](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/walletDetailsPage.dart) | All Spending Summary (reporting/insights), cumulative vs per-period, tap-to-filter |
| `budget/lib/pages/transactionsListPage.dart` | [transactionsListPage.dart](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/transactionsListPage.dart) | History list, scroll-to-top→search shortcut, filter sheet persistence |
| `budget/lib/pages/transactionsSearchPage.dart` | [transactionsSearchPage.dart](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/transactionsSearchPage.dart) | Debounced search, date/amount query parsing |
| `budget/lib/widgets/navigationFramework.dart` | [navigationFramework.dart](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/widgets/navigationFramework.dart) | Root pages, `pagesExtended`, conditional FAB visibility, `AddMoreThingsPopup` |
| `budget/lib/widgets/bottomNavBar.dart` | [bottomNavBar.dart](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/widgets/bottomNavBar.dart) | Customizable 3 shortcuts + More tab, Android Material 3 `NavigationBar`, tap-again scroll-to-top |

---

## 3. Baseline: Mindful Spend Screenshot Observations (No Code Yet)

Observations strictly from the supplied PNG files in `deisgn_insop/` (no runtime verification):

- **`dashboard.png`:** Top title wraps onto two lines (`Mindful / Spend`); hero label wraps (`Today's Intentional / Spend`); `Recent Activity` collides with `Artisan Roasters` row; `Whole Foods Market` subtitle collides with wrapped merchant text; `-$3...` is overlapped by the floating amber `+` button; bottom bar shows `Home` active pill without icon visible clearly in the pill crop.
- **`quick add.png`:** Shows `NEW INTENT`, `$` floating far left away from `0.00`, 2×3 category grid (`Groceries` selected in sage, `Dining`, `Transit`, `Coffee`, `Shopping`, `Bills`), and an optional note input. **No account selector, no expense/income/transfer mode toggle, no numeric keypad, and no explicit Save button.** An amber `+` sits over the right side of the note box while the bottom nav bar remains visible underneath.
- **`history.png`:** Search bar at top; horizontal filter chips (`Time Period` active dark sage, `Category`, `Amount`, and a clipped fourth chip `M...`). Rows wrap merchant names (`Whole Foods / Market`, `Salary / Deposit`) directly across category/timestamp lines. Amber `+` partially covers the `Oct 21` card.
- **`screen.png` (Budget):** Hero reads `$1,240.50 of $3,500`; `This Month` and `+12% saved` pills wrap onto two lines; four category cards (`Food & Dining`, `Housing`, `Entertainment`, `Transport`) show left-of-limit bars. `Housing` is `92% used` with label `Expected` and solid dark sage bar, while `Entertainment` is `95% used` with `Nearing Limit` in red. No Create Budget or Period Picker affordance is visible; amber `+` overlaps the `Transport` card’s bottom right.
- **`insight.png`:** Title `Insights`; segmented period control (`This Week`, `Last Week`, `Month`) wraps and clips bottom descenders of `This Week`; `Total Spent $1,240.50` with `12% less` pill; smooth amber line chart peak clips off the top edge (`Sat`–`Sun`); donut chart (`Top Categories`) displays `$840` in the center without reconciling the `$400.50` gap against `$1,240.50` above; `Groceries 45%` and `Dining 30%` total only `75%`; amber `+` overlaps the `Shopping` insight card.
- **`aetting.png` (Settings):** Groups `Preferences` (`Primary Currency: USD ($)`, `Start of Week: Monday`), `Security & Access` (`Biometric Lock`, `Dark Mode`), and `Notifications` (`Daily Review`, `Budget Threshold Alerts` slider). Toggles use bright blue checkmarks that conflict with the Sage & Amber palette (`DESIGN.md`). Amber `+` overlaps the right edge of the threshold slider (hiding `100%`). No backup/restore or data export section is visible.

---

## 4. Detailed Findings (Code-Backed)

### F1 · Multi-Step Guided Entry Flow & Auto-Save

- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [addTransactionPage.dart#L786-L820](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart#L786-L820), [addTransactionPage.dart#L904-L949](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart#L904-L949)
- **Line range:** `786–820`, `904–949`
- **Observed behaviour (source):** When creating a new transaction and `startInitialAddTransactionSequence` is not false, Cashew optionally opens a `SelectTitle` bottom sheet (`askForTransactionTitle`), then chains into `afterSetTitle()` → `selectCategorySequence()` (main category sheet, plus optional second sheet for subcategory) → `selectAmountPopup()`. Once the user taps the amount sheet’s next button, lines 941–943 immediately call `await addTransaction(); popRoute(context); popRoute(context);` (double-popping out of the editor without returning to the form).
- **Inference:** While quick for repeat entries when title-to-category rules match, chaining up to four modal sheets increases navigation depth and makes it easy to accidentally save before verifying the account, date, or note. The double `popRoute` also couples the amount sheet tightly to navigation stack depth.
- **Proposed decision:** **Adapt.** Open **one** full-height expandable Quick Add sheet containing aligned amount + keypad, expense/income/transfer toggle, default account chip, recent categories grid, and a fixed Save button above the keyboard. Put merchant/title, date, note, tags, and repeat under `More`. Never auto-save on amount completion; always preserve the draft when returning from sub-pickers (like Account or Split Editor).
- **Confidence:** High (direct source inspection).
- **Proposed test:** Widget/integration test: open Quick Add, enter `₹245.00`, switch category, open/close Account picker, verify amount and note remain intact, verify single explicit Save posts once and pops once.

---

### F2 · Duplicate-Submit Lock & Progressive Bottom CTA

- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [addTransactionPage.dart#L391-L404](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart#L391-L404), [addTransactionPage.dart#L2096-L2135](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart#L2096-L2135)
- **Line range:** `391–404`, `2096–2135`
- **Observed behaviour (source):** `addTransaction()` guards persistence with a boolean `lockAddTransaction` and awaits `SchedulerBinding.instance.endOfFrame` before releasing it and triggering `savingHapticFeedback()`. At the bottom of the form, a single full-width CTA button changes label and action depending on missing fields: `"select-category"` → `"enter-amount"` → `"add-transaction"` / `"save-changes"`.
- **Inference:** The progressive CTA teaches the user the single next required action without showing scary red validation errors prematurely, and the frame-level lock reduces accidental double-tap submits (though an idempotency key in the database is still required for full safety).
- **Proposed decision:** **Adopt.** Use both a UI in-flight submission guard (paired with haptic feedback) *and* a DB-level idempotency key. Keep the bottom Save button visible and progressive (`Enter amount` / `Select category` / `Save`, or `₹X unassigned` when editing a split).
- **Confidence:** High (direct source inspection).
- **Proposed test:** Automated test simulating rapid double-tap on Save (and slow fake repository write); verify exactly one event is committed and UI remains responsive.

---

### F3 · Amount Preservation vs. Income/Expense Flag Side Effect on Category Change

- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [addTransactionPage.dart#L186-L202](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart#L186-L202), [addTransactionPage.dart#L218-L234](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart#L218-L234)
- **Line range:** `186–202`, `218–234`
- **Observed behaviour (source):** `setSelectedCategory()` preserves `selectedAmount`, resets `selectedSubCategory = null` when the main category changes, and—when `setIncome` is true—silently flips `selectedIncome` to match `category.income` (lines 194–196). `setSelectedAmount()` rejects `NaN` and `±infinity` on `double` input.
- **Inference:** Preserving the amount when switching categories is good UX. Silently flipping income/expense based on a category’s default can surprise users if they intentionally toggled the transaction type first. Using `double` for entered amounts also introduces floating-point risk (see H2).
- **Proposed decision:** **Adapt.** Preserve the entered amount when changing categories and clear invalid subcategory selections. However, make the explicit Expense / Income / Transfer segmented control authoritative—filter categories to match the mode rather than silently flipping mode on category tap. Store amounts as integer minor units (paise) rather than `double`.
- **Confidence:** High (direct source inspection).
- **Proposed test:** Unit + widget test: enter `₹500`, select Expense, tap a category, confirm amount stays `₹500` and mode stays Expense.

---

### F4 · Account / Wallet Picker Pattern

- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [addTransactionPage.dart#L1402-L1474](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart#L1402-L1474)
- **Line range:** `1402–1474`
- **Observed behaviour (source):** Wallets appear as inline selectable chips (`SelectChips`). When the user has more than 3 wallets (and is not in double-column layout), a leading expand button (`extraWidgetBefore`) opens `selectWalletPopup(...)` at line 1433. A trailing button (`extraWidgetAfter`) opens `AddWalletPage`. Long-pressing any wallet chip pushes its edit screen.
- **Inference:** Inline chips allow 1-tap account switching for typical users (cash / bank / card), while the `> 3` overflow picker keeps the horizontal strip clean for users with many accounts. Long-press editing is a nice shortcut but should not be the only way to edit an account.
- **Proposed decision:** **Adopt (with minor simplification).** Show default account chip pre-selected in Quick Add with inline quick-switch chips for ≤ 3 accounts and a `"More"` sheet trigger for > 3 accounts. Do not include inline `"Add wallet"` in the first-iteration fast-entry sheet if it adds clutter; manage accounts from Avatar → Tools.
- **Confidence:** High (direct source inspection).
- **Proposed test:** Widget test with 1, 3, and 6 accounts: verify default account is pre-selected, 1-tap switch works at ≤ 3 accounts, and overflow picker updates draft without losing amount or category.

---

### F5 · Category & Subcategory Selection vs. Split Receipts

- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [addTransactionPage.dart#L2011-L2019](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart#L2011-L2019), [addTransactionPage.dart#L3860-L3967](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart#L3860-L3967), [billSplitter.dart#L39-L50](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/billSplitter.dart#L39-L50)
- **Line range:** `2011–2019`, `3860–3967`; `billSplitter.dart:39–50`
- **Observed behaviour (source):** `selectCategorySequence` opens `SelectCategoryWithIncomeExpenseSelector` (which can toggle all vs. income/expense-only categories and launch reordering). If the chosen main category has subcategories, it immediately opens a **second** bottom sheet with a `"None"` option (lines 3897–3956). On the main form, subcategories also appear inline as `SelectSubcategoryChips` (lines 2011–2019). Separately, `billSplitter.dart` models `BillSplitterItem` with `List<SplitPerson> userAmounts` — it splits bills among *people*, not across *categories* of one payment.
- **Inference:** Showing subcategories inline as toggleable chips removes a modal hop for routine edits. Cashew’s codebase does **not** provide a multi-category receipt split editor in the inspected files, so Mindful Spend must design that flow from scratch.
- **Proposed decision:** **Adapt / New flow.** Keep the 2×3 recent-categories grid (seen in `quick add.png`) plus an overflow `"All"` sheet. Add inline subcategory chips only if subcategories are enabled. Add an explicit `"Split receipt"` action in Quick Add that launches the dedicated Allocation Editor (payment total, editable category rows, live remainder, `Assign remainder`, disabled Save until exact).
- **Confidence:** High (direct source inspection).
- **Proposed test:** Widget test: single-category entry takes ≤ 1 tap on category (no second sheet); Split Editor rejects ₹0.01 mismatch and returns the completed allocation list to Quick Add without creating a second payment.

---

### F6 · Draft Protection & Mistake Recovery (Discard, Delete, Linked Transfers, Undo)

- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [addTransactionPage.dart#L713-L721](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart#L713-L721), [addTransactionPage.dart#L2023-L2070](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart#L2023-L2070), [addTransactionPage.dart#L3438-L3525](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/addTransactionPage.dart#L3438-L3525)
- **Line range:** `713–721`, `2023–2070`, `3438–3525`
- **Observed behaviour (source):**
  - **Discard:** `WillPopScope`, the app-bar back button, and drag-down-to-dismiss all compare `createTransaction()` against `transactionInitial` (new entry) or `widget.transaction` (edit) and show `discardChangesPopup` only when dirty.
  - **Delete:** `deleteTransactionPopup` prompts for confirmation, runs `checkToDeleteCloselyRelatedBalanceCorrectionTransaction()`, deletes the row via `database.deleteTransaction(...)`, and opens a snackbar (`"deleted-transaction"`) **without an Undo action button**.
  - **Linked transfer asymmetry:** Lines 3510–3520 let the user tap `"only-current"` or `"delete-both"` when deleting a balance-transfer leg (and lines 476–530 prompt similarly on edit).
- **Inference:** Dirty-checked discard confirmation prevents accidental loss of typed drafts without annoying users who immediately back out of an empty sheet. However, lacking Undo after delete increases anxiety on accidental taps, and allowing `"only-current"` deletion on an internal transfer violates double-entry integrity (orphaning one leg and inventing/destroying money).
- **Proposed decision:**
  - **Adopt:** Dirty-check before discard on back/swipe-down (use Flutter’s modern `PopScope` instead of deprecated `WillPopScope`).
  - **Reject:** Allowing `"only-current"` deletion or asymmetric edits on linked internal transfers. Transfers must be voided/deleted and edited atomically as a single event with two postings.
  - **Adapt:** Add an **Undo** action to the snackbar after voiding/deleting a transaction (backed by soft-void/atomic restore).
- **Confidence:** High (direct source inspection).
- **Proposed test:** Integration test: (1) open empty Quick Add and swipe down → closes immediately; (2) enter amount and swipe down → shows Discard confirmation; (3) void an internal transfer → both account legs reverse together, tapping Undo restores both legs.

---

### F7 · Budget Detail & Bidirectional Chart Filtering

- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [budgetPage.dart#L162-L230](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/budgetPage.dart#L162-L230), [budgetPage.dart#L510-L565](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/budgetPage.dart#L510-L565)
- **Line range:** `162–230`, `510–565`
- **Observed behaviour (source):** `BudgetPage` pairs a `PieChartWrapper` with category breakdown rows. Tapping a pie slice highlights the corresponding category row; tapping a category row calls `_pieChartDisplayStateKey.currentState?.setTouchedCategoryPk(...)` (or clears selection when tapped again). `PieChartOptions` provides clear selection, edit category limits (`EditBudgetLimitsPage`), and a toggle for showing all subcategories vs. rolled-up main categories. Past cycles are accessible via `PastBudgetsPage` (line 363).
- **Inference:** Bidirectional chart↔list sync makes category exploration intuitive without leaving the budget screen. Having an explicit clear-selection control and a direct path to edit category caps improves discoverability compared to our `screen.png` mockup (which lacks Create/Edit budget controls and has inconsistent `92% Expected` vs `95% Nearing Limit` labeling).
- **Proposed decision:** **Adapt.** On Mindful Spend’s Budget tab, keep the calm sage/amber progress cards from `screen.png` (fixing inconsistent threshold labels and adding a visible Period Picker + Edit Limits button). On Insights, adopt bidirectional donut-slice ↔ category-list highlighting with a clear-selection chip and tap-through to filtered History.
- **Confidence:** High (direct source inspection).
- **Proposed test:** Widget test: tap a donut slice → matching category row highlights and subtotal updates; tap the same slice again (or Clear) → selection resets.

---

### F8 · Reporting / Insights (`WalletDetailsPage`) & Transaction History

- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [walletDetailsPage.dart#L285-L450](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/walletDetailsPage.dart#L285-L450), [transactionsListPage.dart#L47-L157](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/transactionsListPage.dart#L47-L157), [transactionsSearchPage.dart#L45-L120](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/pages/transactionsSearchPage.dart#L45-L120)
- **Line range:** `walletDetailsPage:285–450`; `transactionsListPage:47–157`; `transactionsSearchPage:45–120`
- **Observed behaviour (source):**
  - `WalletDetailsPage` serves as the “All Spending Summary” with period selection, a `netAllSpendingTotal` toggle switching between **cumulative** and **per-period** charts (lines 422–442), and chart-tap cross-filtering (`onEntryTapped` sets `selectedDateTimeRange` and animates back to tab 0, lines 289–303).
  - `TransactionsListPage` persists filter strings, shows a visual indicator (`SelectedIconForIconButton`) when filters are active, offers a dedicated search route, and uses a clever tap-active-tab shortcut: if already scrolled to top, tapping the tab again pushes `TransactionsSearchPage` (lines 47–51).
  - `TransactionsSearchPage` debounces queries by 500 ms and supports special date/amount parsing in the search box.
- **Inference:** Explicit labeling of cumulative vs. per-period totals prevents the exact ambiguity seen in `insight.png` (`$1,240.50` total vs `$840` donut center). Filter-active indicators and debounced search scale well for large ledgers.
- **Proposed decision:** **Adapt.** Include one shared period + account filter across Insights, clearly label whether the donut shows a positive-category subtotal vs. net total, and let users tap a chart point or category to open filtered History. Adopt debounced search and an active-filter indicator on `history.png`. Keep `scrollToTop` on re-tapping an active bottom tab; defer auto-opening search on second tap unless user testing shows demand.
- **Confidence:** High (direct source inspection).
- **Proposed test:** Widget/integration test: tap a day point on Insights line chart → navigates to History pre-filtered to that date range; active filter badge is visible and Clear resets the list.

---

### F9 · Navigation Structure & Floating `+` Visibility

- **Repository:** `jameskokoska/Cashew`
- **Commit/Ref:** `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`
- **Permalink:** [navigationFramework.dart#L356-L382](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/widgets/navigationFramework.dart#L356-L382), [navigationFramework.dart#L509-L526](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/widgets/navigationFramework.dart#L509-L526), [bottomNavBar.dart#L38-L70](https://github.com/jameskokoska/Cashew/blob/9cfbe50c16d95429891d44faf5f2c77a3abdb93b/budget/lib/widgets/bottomNavBar.dart#L38-L70)
- **Line range:** `navigationFramework:356–382`, `509–526`; `bottomNavBar:38–70`
- **Observed behaviour (source):** Cashew uses a 4-destination bottom bar (`Home`, `Transactions`, `Budgets`, `More`, with the first 3 customizable) backed by `FadeIndexedStack` preserving state across tabs. `WalletDetailsPage` (Insights) lives in `pagesExtended` (index `7`). Crucially, line 521 restricts the floating `+` button via `condition: [0, 1, 2, 14].contains(currentPage)` — hiding it on `More/Settings` (index 3/4), `Notifications` (6), `Accounts` (8), and other non-entry pages. Tapping the active tab scrolls that tab back to the top.
- **Inference:** Preserving tab scroll state feels instantaneous. Restricting `+` visibility to primary ledger tabs directly solves the overlap clutter visible on `quick add.png` and `aetting.png`—and because Mindful Spend uses a **separate persistent One UI-inspired `+` button** beside the 4-tab capsule, the main screens must also reserve bottom padding so the `+` never covers card text (fixing `dashboard.png`, `history.png`, `screen.png`, and `insight.png`).
- **Proposed decision:** **Adapt.** Use the user-selected 4-tab floating capsule (**Home · Budget · Insights · History**) plus the **separate** amber `+` button only on those four top-level tabs. Hide the entire capsule + `+` on Quick Add, Split Editor, Settings, and Tools. Preserve tab scroll state (`StatefulShellRoute` in `go_router`), and tap-again-to-scroll-to-top. Do **not** adopt customizable nav bar slots for v1 (adds complexity with little benefit when Insights is already a primary tab).
- **Confidence:** High (direct source inspection).
- **Proposed test:** Widget test across all routes at `320dp` width and default width: confirm `+` and capsule are hidden on Quick Add, Split Editor, and Settings; confirm all bottom-row list items remain fully visible above the bar + system inset.

---

## 5. Flow Comparison: Cashew vs. Mindful Spend Mockups vs. Target Design

| Task / Flow | Cashew (from source) | Mindful Spend Mockups (from PNGs) | Target Design (Proposed) |
|---|---|---|---|
| **Common 1-category expense** | FAB → (optional Title sheet) → Category sheet → (optional Subcategory sheet) → Amount sheet → auto-save + double pop. **~4–6 taps, 2–4 modal sheets.** | FAB → `quick add.png` has **no keypad, no account selector, and no Save button** (incomplete flow). | `+` → single Quick Add sheet (amount + keypad focused, default account, 2×3 recent categories, fixed Save). **~4–6 taps, 1 sheet, explicit Save.** |
| **Multi-category split receipt** | Not present as category split in inspected files (`billSplitter.dart` is social/people split). | Missing from mockups. | Quick Add → `Split receipt` → Allocation Editor (live remainder, `Assign remainder`, Save disabled until exact) → back to Quick Add → Save. |
| **Switch account during entry** | Inline chips (1 tap for ≤ 3 wallets); expand button → `selectWalletPopup` for > 3 wallets. | Missing from `quick add.png`. | Default account pre-selected; 1-tap inline chips (≤ 3) or `"More"` sheet (> 3). Draft preserved. |
| **Recover from accidental back/swipe** | `WillPopScope` dirty check → `discardChangesPopup`. | Unspecified. | `PopScope` dirty check → Discard confirmation only if modified. Empty sheet closes immediately. |
| **Recover from accidental delete** | Confirm dialog → delete → snackbar (**no Undo**). Linked transfers allow `"only-current"` (risk of orphan leg). | Unspecified. | Confirm / soft-void → atomic reversal (both legs for transfers) → snackbar **with Undo**. |
| **Explore budget category spending** | `BudgetPage`: bidirectional pie slice ↔ row highlight, clear selection, edit limits, past cycles. | `screen.png`: static cards, inconsistent `92% Expected` vs `95% Nearing Limit`, no period picker or edit button. | Shared period picker, consistent threshold text + icons, Edit Limits CTA, and bidirectional donut↔list highlight on Insights. |
| **Filter & search history** | `TransactionsListPage` + `TransactionsSearchPage`, persisted filters, active-filter icon, 500 ms debounce. | `history.png`: search bar + clipped horizontal chips (`M...`); merchant text collides with subtitle. | Adaptive rows, accessible scrollable chips + `All filters`, active-filter badge, debounced search. |
| **Primary navigation** | 4-tab bar (`Home`, `Tx`, `Budgets`, `More`), Insights in `pagesExtended`, FAB hidden on Settings/utility pages. | 4-tab capsule (`Home`, `Budget`, `Insights`, `History`), duplicate `+` overlaps content on every screen including Settings & Quick Add. | Persistent 4-tab capsule + separate amber `+` on top-level tabs only; hidden on forms/settings. Avatar → Tools/Settings. |

---

## 6. Unresolved Questions & Evidence Gaps

1. **No live usability evidence:** Tap counts and cognitive-load assessments are inferred from source code and static screenshots. Run the proposed beta study (20–30 Android users, synthetic receipts) before claiming `< 5s` entry or `9/10` unaided split completion.
2. **Dark mode & Profile/Tools screens:** Neither `deisgn_insop/` nor Cashew’s static code in this pass establishes Mindful Spend’s final dark-mode palette or Profile/Tools IA. (Cashew routes account/category/settings management through `MoreActionsPage`.)
3. **Subcategory need in v1:** Confirm whether Mindful Spend v1 needs inline subcategory chips inside Quick Add or whether flat categories + tags + multi-category splits cover the target user’s needs without extra cognitive load.
4. **Auto-save / quick-entry preference:** Some power users may eventually want Cashew’s optional `"enter title first → auto-suggest category"` flow. Keep merchant suggestions non-destructive and defer the chained-sheet wizard until post-v1 validation.

---

## 7. Suggested Acceptance Criteria for Downstream Docs

- Single Quick Add sheet with amount, mode toggle (`Expense` / `Income` / `Transfer`), account chip, recent category grid, expandable `More` section, and fixed Save button above the keyboard.
- Explicit Draft Preservation rule: opening and closing any sub-picker (Account, Category, Split Editor, Date) never clears entered amount, note, or merchant.
- Explicit atomic transfer rule: no UI option may delete or edit only one leg of an internal transfer.
- Void/delete snackbar provides a working **Undo** action.
- Navigation bar and separate `+` button appear only on the 4 top-level tabs (`Home`, `Budget`, `Insights`, `History`) and never overlap card content or form inputs (including at `320dp` width and large text).
- Budget and Insights share consistent period/account scoping, label cumulative vs. per-period totals explicitly, and support bidirectional category highlighting + drill-down to filtered History.
