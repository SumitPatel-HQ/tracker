# Mindful Spend • Product and engineering audit

30 December 2026 · Working name · Android first · Research handoff for Helium and Astra

## 1. Recommendation

Build around one repeatable task. A shopper leaves a supermarket, records one payment, divides it among categories and immediately sees how much is left for the month. Keep the common one-category path fast. Let the shopper correct the split later without duplicating the payment.

**Selected by Sumit** — Sage & Amber screens, separate One UI-inspired navigation capsule and add action, split purchases, Cashew for design and money behaviour, Actual Budget for money behaviour, fl_chart for charts. Preserve user control of data. Use independent implementation.

**Recommended defaults pending product approval** — Flutter and Dart, Android first, local-only ledger, manual accounts, INR suggested at setup, one currency per ledger, no sign-in, no remote analytics. Target personal use and a credible public beta. The existing codebase has not been supplied or inspected. Inventory any existing data and code before deciding on a rewrite.

**Why the technology decision changed** — React Native originally benefited from the developer’s React experience. The selected chart package depends on Flutter. A second embedded UI runtime just for charts would add build and testing work. Choose one Flutter application and retain Astra for implementation. This supersedes the Expo package list, including Expo Router, Expo SQLite and Reanimated.

**Evidence boundary** — This is a focused static review of selected GitHub files, official documentation, the supplied layouts, DESIGN.md and earlier research. No apps were executed, no user data was inspected and no full security audit was performed. The quoted store review is a user need. It does not prove current Cashew capabilities or absence of data collection. No new competitor survey was performed.

## 2. What to take from the references

| Evidence | Finding | Product decision |
|---|---|---|
| C1 · Cashew entry | Category selection combines income/expense choice with a sheet, then returns a main and optional subcategory. The editor also invokes a wallet picker around line 1433. | Keep amount, account, category and Save in reach. Preserve the amount when changing categories. Use a separate allocation editor only on demand. |
| C2 · Cashew data | Transaction fields include a real-valued amount, wallet, category, subcategory, due date and paid state. Category plus subcategory describes a hierarchy. It does not establish arbitrary allocation across categories. | Use integer minor units and separate allocations. Keep the scheduled occurrence distinct from the posted payment. |
| C2 · Budget filters, lines 76–110 | Default filter handling treats income, debt/credit and balance corrections separately. | Write down exactly which records contribute to each total. Keep corrections visible in history and out of consumption. |
| C2 · Lines 376–456 | Category limits and associated titles have their own structures. | Independent category caps and editable merchant suggestions are useful. Suggestions never silently reclassify past purchases. |
| A1 · Actual | recalculateSplit sums child amounts and attaches a mismatch error when the parent differs. | Show the remainder live. Our save operation rejects incomplete splits and commits related rows together. |
| A2 · Actual docs | Users can allocate a remainder, including proportional sharing and treatment of leftover cents. | Start with manual entry and Assign remainder. Add proportional distribution only after rounding tests. |
| A3 · Actual docs | Transfer classification depends on whether both accounts belong to the budget. | Initially use one tracked set. Both legs of an internal transfer are linked and excluded from income and expenses. Revisit boundary rules before adding off-budget accounts. |
| A4 · Imports | Actual handles duplicate avoidance during import. | Introduce preview, potential match review and stable import IDs before shipping CSV import. |
| F1–F3 · fl_chart | Flutter package, adjustable line smoothing and overshoot protection, pie centre space. | Render a spending trend and a ring with a centre label. Keep calculations outside the chart package. |

### Source register

The GitHub links point to the default branches at review time. Blob prefixes identify the file versions read. Capture commit permalinks for the downstream audit before relying on changing line numbers.

| ID | Source | Git blob prefix |
|---|---|---|
| C1 | [budget/lib/pages/addTransactionPage.dart](https://github.com/jameskokoska/Cashew/blob/main/budget/lib/pages/addTransactionPage.dart#L3860-L3905) | `2b04edc59f12` |
| C2 | [budget/lib/database/tables.dart](https://github.com/jameskokoska/Cashew/blob/main/budget/lib/database/tables.dart#L274-L342) | `486bc796f2c4` |
| A1 | [packages/loot-core/src/shared/transactions.ts](https://github.com/actualbudget/actual/blob/master/packages/loot-core/src/shared/transactions.ts#L97-L111) | `a22f5613c6e2` |
| F1 | [pubspec.yaml](https://github.com/imaNNeo/fl_chart/blob/main/pubspec.yaml#L1-L20) | `a59604ad1254` |
| F2 | [lib/src/chart/line_chart/line_chart_data.dart](https://github.com/imaNNeo/fl_chart/blob/main/lib/src/chart/line_chart/line_chart_data.dart#L202-L245) | `d382b4903b23` |
| F3 | [lib/src/chart/pie_chart/pie_chart_data.dart](https://github.com/imaNNeo/fl_chart/blob/main/lib/src/chart/pie_chart/pie_chart_data.dart#L15-L56) | `92ed60079316` |

- [A2 · Actual split transactions](https://actualbudget.org/docs/transactions/split-transactions/) · [A3 · Transfers](https://actualbudget.org/docs/transactions/transfers/) · [A4 · Imports](https://actualbudget.org/docs/transactions/importing/)
- [Cashew overview](https://github.com/jameskokoska/Cashew) · [Actual Budget repository](https://github.com/actualbudget/actual) · [fl_chart release](https://pub.dev/packages/fl_chart) · [Android accessible controls](https://developer.android.com/guide/topics/ui/accessibility/apps)
- Inputs supplied by Sumit — original seven-screen overview, navigation reference, dashboard.webp, history.webp, screen.webp (budget), quick add.webp, aetting.webp (settings), insight.webp and DESIGN.md. Profile is overview-only. There is no final dark-mode screen.

## 3. Prior research and product scope

The earlier survey identified overlapping products. Cashew already covers flexible budgets and recurring records. Actual provides strong budgeting and transaction workflows. Bagels suggested templates and shortcuts, My Expenses suggested mature account management, and MoneyWallet gave a conventional mobile reference. Earlier GitLab examples suggested forecasting (Pocket Envelopes), fixed/variable spending (CoinCompass) and exchange formats (MyExpenses copy). Earlier store research found automatic capture in FinArt, local manual tracking in Daily Hisab and daily allowances in Spense. These observations are background only. Popularity does not establish correctness or a competitive advantage.

**Opportunity** — Test whether people who mix groceries, cleaning supplies and personal purchases can keep accurate budgets with little effort. Fast offline entry and a clear correction flow are the first hypotheses. The single review does not establish market size, willingness to pay or retention.

**Beta plan** — Invite 20–30 Android users who make mixed purchases. With consent, time one routine entry, one three-category receipt and one later refund. Use synthetic receipts. Record task success, accounting mistakes, time to correct and week-four usage through voluntary feedback. Target a median under five seconds for repeat single-category entries, at least 9 of 10 unaided split completions and zero reconciliation errors. These are proposed targets. Collect no private transaction details. Test on the Galaxy A16 and at least one smaller viewport.

## 4. Financial contract

### The one-receipt test

An account opens with ₹10,000. A single ₹2,450 payment at a supermarket covers groceries ₹1,600, household ₹650 and personal care ₹200. A later ₹150 refund applies to household. All entries fall in the same cycle.

| Measure | After purchase | After refund |
|---|---:|---:|
| Account balance | ₹7,550 | ₹7,700 |
| Posted financial events | 1 | 2 |
| Groceries | ₹1,600 | ₹1,600 |
| Household, net | ₹650 | ₹500 |
| Personal care | ₹200 | ₹200 |
| Net spending | ₹2,450 | ₹2,300 |
| Remaining from ₹8,000 budget | ₹5,550 | ₹5,700 |

History shows one purchase with three expandable lines, plus one linked refund. A category-filtered result shows the matched allocation and the full receipt amount with distinct labels. A filtered subtotal sums only matching allocations. Editing the distribution changes category reports without changing the bank balance. Refuse a change that would invalidate an existing refund unless resolved in the same operation.

### Proposed data model

| Entity | Ownership and key constraints |
|---|---|
| Ledger | One currency and minor-unit scale, reporting zone, cycle anchor. A display preference cannot relabel historic money. |
| Account | Stable ID, ledger ID, kind, archive flag. Opening amount recorded once as a balance event. |
| Event | Stable ID, kind, effective local date, UTC timestamp, merchant, note, idempotency key, optional original event ID. |
| Posting | Event ID, account ID, signed minor units. One for a purchase, two equal and opposite for an internal transfer. |
| Allocation | Event ID, category ID, positive minor units, stable order, optional original allocation ID on refunds. One allocation even on an ordinary purchase. |
| Category and tag | Archive referenced categories. Optional parent for grouping. Tags are independent of allocation totals. |
| Budget and cap | Cycle, total limit, optional per-category limit. Caps constrain the same spending as the total. Never add them to the total. |
| Schedule and occurrence | Unique schedule plus due date, status, optional unique posted event link. A reminder has no balance effect. |
| Preferences and schema metadata | Theme, alert levels, lock timeout, schema version, export version. Keep secrets outside settings. |

Use foreign keys, indexes on account/event, event date and allocations by category, and atomic writes. Validate cross-row sums inside the transaction. Prevent repeated taps from submitting twice. Archive accounts with history. Preserve auditability through explicit reversals or atomic voids with undo, never orphaned children.

### Calculation rules

- Parse decimal input directly into integer minor units. ₹10.50 becomes 1050 paise. Reject precision beyond the ledger scale. Convert to doubles only for presentation.
- Balance = sum of signed posted account movements including the opening event. Expense allocations sum to the absolute purchase amount. Refund allocations sum to the credit and cannot exceed the remaining refundable amount on each original line.
- Spending = posted purchase allocations less posted refund allocations by effective date. A later-cycle refund reduces spending in that later cycle. It may produce a negative category value. Show that credit explicitly.
- Income excludes transfers, refunds, opening amounts and balance corrections. A cash withdrawal to tracked cash, a credit card repayment and a savings transfer between owned accounts are internal transfers. A card purchase is spending. Interest and fees are separate expenses.
- Remaining budget = limit + applicable carry − net spend. Carry defaults to zero. Preserve negative values in overspent states. A zero limit has no percentage. Track uncategorized spending in a visible bucket.
- Daily allowance = max(0, remaining budget − qualifying unpaid commitments) divided by remaining calendar days including today, rounded down to minor units. ₹12,000 less ₹3,000 over 15 days gives ₹600. Show any shortfall separately. This is a budget estimate, not a guarantee of available cash. When a bill posts, remove its reservation in the same transaction.
- A cycle starting on the 25th runs through the 24th. Use half-open date intervals. Clamp anchors 29–31 to each month’s final day and recompute from the original anchor next month. Avoid converting local calendar days to fixed 24-hour intervals.
- Manual splits show an unassigned or overallocated amount. Disable Save until exact. Equal split of ₹100 over three rows yields ₹33.34, ₹33.33, ₹33.33 in stable order. If proportional sharing is added, allocate whole paise by largest fractional remainder, breaking ties by stable row order. Never change amounts silently.
- Optional future savings rate = (income − net spending) / income. Hide the percentage for nonpositive income. Compare equal elapsed periods and label the baseline. If it is zero, use the absolute change.

## 5. Screen audit and visual rules

| Screen | Problem observed | Required behaviour |
|---|---|---|
| Dashboard | Title wraps, hero label crowds amount, recent activity collides with merchants. ₹ equivalent of sample monthly limits differs across screens. | Keep Today prominent, then remaining allowance and budget with explicit spent/limit labels. Put recent activity directly below. Offer account filtering, hide amounts and optional upcoming bills. Reuse one budget query for the same period and scope. |
| Quick Add | Currency floats away from 0.00. Plus covers the note. The close-up lacks Save. | Full-height expandable sheet, aligned currency and keypad, expense/income/transfer, default account, recent categories and fixed Save above keyboard. Merchant, date, notes, payment method, tags and repeat under More. Preserve drafts on picker return. |
| Split editor | Missing from the original screens. | Show payment total, editable category rows, live amount left, Add category and Assign remainder. Never ask for a second bank payment. Back returns the draft. Confirm destructive discard. Edit the whole receipt from History. |
| History | Merchant wraps over timestamp. Last filter is partially visible. | Adaptive row height, right-aligned amount, accessible horizontal filters and an All filters action. Search title, merchant, category and note. Group by date with daily net spending. Offer edit, duplicate, refund, void and undo. |
| Budget | Period chip wraps and Create is absent in the close-up. Housing shows 92% used while other near-limit states use different logic. | Period picker, create/edit/archive, overall limit, category caps and consistent alert thresholds. Show actual remaining and used percentage. If visible categories are exhaustive, sample amounts left total 695.50, leaving 545 unexplained against 1,240.50. Label unallocated money or show omitted categories. |
| Insights | Period labels wrap, the line peak clips and the ring centre shows 840 against 1,240.50 above. | Use one period/account filter. Distinguish net and gross amounts. If 840 is a subset, label that subset and account for 400.50 separately. Tap a point or category to open matching History. |
| Profile | Overview shows Pro, connected banks and sign-out with no supporting flows. | Avatar opens local tools including accounts, categories, schedules, data, settings and help. Hide subscriptions and sign-out until the service exists. Keep savings milestones for a real goals workflow. |
| Settings | Plus overlaps alerts. Dark mode is in security. Blue toggles conflict with palette. | Use appearance, preferences, security, reminders, data and About groups. Add threshold value, reminder time, lock timeout, backup status and a clearly separated reset action. |
| Global | Repeated floating actions cover content. Bell and avatar lack fully specified destinations. | Persistent Home, Budget, Insights and History capsule with independent amber +. Avatar opens tools. Bell opens local alerts or is hidden until available. No second + over forms or settings. |

### Design system translation

Use the supplied DESIGN.md tokens. Surface #F4FCF0, elevated #FFFFFF, body #161D17, muted #434842, primary #4D6450, soft sage #8FA891, amber #FFC255 and dark amber #7E5700. Use dark ink on light amber. Keep light amber out of small text against pale surfaces. Use semantic text with an icon for warnings. Validate contrast in both themes before release.

Manrope display 48/56 weight 800 and 36/44 weight 700, headings 24/32 or 20/28 weight 600, body 16/24 or 18/28. Hanken Grotesk labels 14/20 and 12/16. Translate to scalable Flutter text. Base spacing 8, gutters 16, standard margin and card padding 24, card radius 20, progress height 12. Compact spacing may shrink before text clips. Use toned surfaces, light shadows and reduced motion support.

Navigation proposal in logical pixels — 64 high capsule, separate 64 rounded-square +, 12 gap and 16 side margins. At width 320 this leaves 212 for four tabs, or 53 each. Respect safe areas and 48 minimum touch targets. Reserve content padding for the full bar and system inset. Remember scroll state. Animate selected pill, expose labels and selected semantics to screen readers. Test three-button and gesture modes, large text, ₹1,23,45,678.90 and long merchant names.

### Chart contract

- Use fl_chart 1.3.2 as the observed candidate. F1 declares Dart >=3.6.2 and <4.0.0, Flutter >=3.27.4. Confirm resolution against the chosen stable Flutter SDK and commit the app lockfile. These are package constraints, not a tested application build.
- LineChart reads daily posted net spending in local date order, including empty elapsed days as zero. Future days stay blank. Keep negative refunds visible. Compute headroom from min and max, allow zero-range series, and test the largest point and tooltip. Prefer sage line and amber focus from DESIGN.md. Enable overshoot protection and revert to straight segments if interpolation invents extrema.
- PieChart uses positive category values only. When a net category becomes negative, show a separate credits row and label the ring as positive category subtotal. Reconcile that subtotal less credits to the headline. Group small categories into Other. Place centre text in a measured overlay and expose an equivalent list. Never draw a fake ring for zero data.
- Use native progress indicators for budgets. Clamp the painted bar to its track but show actual overspending in text. Each chart needs accessible summaries, touch and text equivalents, zero/loading/error states and a route to filtered transactions.

## 6. Technology, privacy and delivery

| Concern | Proposed choice | Verification gate |
|---|---|---|
| Runtime | Stable Flutter and Dart, Material components with custom theme | Record SDK versions, resolve dependencies and build on Windows for Android. |
| App boundaries | Riverpod, go_router, feature folders, pure Dart financial rules | Keep business calculations independent of widgets and plugins. |
| Persistence | Drift over SQLite with migrations | Prove foreign keys, rollback, migration from a previous fixture and reactive updates. |
| Security | Evaluate a maintained encrypted SQLite build compatible with Drift, flutter_secure_storage and local_auth | Confirm actual file encryption on device, lock fallback and backup recovery before claims. Biometric gating alone does not encrypt the database. |
| Device services | flutter_local_notifications, intl, timezone, file_picker, share_plus and csv as candidates | Verify permission denial, timezone changes, duplicate prevention and export safety. |
| Charts and tests | fl_chart, flutter_test, integration_test, golden screenshots, GitHub Actions | Run static analysis, domain, database, widget and real-device tests. |

Flow — Flutter views → state controllers → use cases → pure ledger rules and repository interfaces → Drift transactions. Reporting queries supply immutable aggregates to the dashboard and charts. Device services sit behind adapters. Never store a second manually updated balance in the UI.

**Recovery is a release gate.** Use a versioned portable encrypted backup with an independent recovery secret and vetted libraries. Avoid home-grown cryptography. Restore into staging, validate schema, counts, references and balances, preview, then atomically replace with rollback available. Test reinstall on a second device, wrong password, damaged file and interrupted restore. CSV is a readable export with a privacy warning. It cannot restore settings or links. Review Android automatic backup rules, logs, notification previews and recent-app snapshots. Never claim the developer cannot access data without checking outbound traffic, dependencies and storage behaviour.

## 7. Delivery sequence

| Stage | Deliverable | Exit condition |
|---|---|---|
| 0 · Inventory | Existing project and data inventory, SDK and database encryption prototype, design tokens | Document migration decision and demonstrate recovery on device before real data. |
| 1 · Ledger | Setup, accounts, categories, opening balances, single and split entries, refunds, transfers, history | Receipt example passes. A failed write or double tap never produces an extra posting. |
| 2 · Daily use | Floating navigation, Quick Add, edit, search, budget cycle, caps, allowance, reminders and charts | Same-scope totals reconcile. No clipped labels, duplicate reminders or covered actions. |
| 3 · Beta | Privacy controls, backup/restore, CSV export, dark theme, empty states and accessibility | Restore after reinstall, permission denial and physical-device checks pass. |
| Later | Templates, merchant rules, calendar, CSV import, rollover, savings goals, subscription hub, debts, credit billing, widgets and advanced comparisons | Prioritize observed user friction. |
| Separate investigations | Notification capture, receipt OCR, voice, synchronization, shared households, currency conversion and purchase simulations | Require new privacy, permission, accounting and demand review. |

### Minimum regression set

| ID | Scenario | Expected result |
|---|---|---|
| T01 | ₹2,450 receipt and ₹150 refund | Exact table in section 4 for all projections. |
| T02 | Missing or excess ₹0.01, double tap, forced write failure | Invalid amounts rejected, valid submit posts once, failure leaves no partial rows. |
| T03 | ₹100 evenly across three lines | 3334 + 3333 + 3333 paise. Same result after reopening. |
| T04 | Move ₹500 from bank to cash, repay a card | Net owned balances unchanged, no spending or income added. |
| T05 | ₹650 household line already refunded ₹150 | Reject another ₹500.01. Accept ₹500 once. |
| T06 | Start on 31st in a leap year | Feb 29 starts a new cycle, Mar 31 restores the anchor. |
| T07 | ₹12,000 remaining, ₹3,000 due, 15 days | ₹600 per day before and immediately after posting that bill on the same date. |
| T08 | Empty, flat, negative and very large chart series | No invalid divisions, hidden credits or clipped points. Text and drill-down totals match. |
| T09 | Wrong password, broken file, app termination during restore | Prior ledger remains readable and unchanged. |
| T10 | 320 logical pixels, large text, keyboard and bottom safe area | Save reachable, no merchant or filter collisions, all navigation actions labeled. |

### Decisions still open

Confirm existing code and data, Android-only versus later iOS release, single versus multiple currencies, distribution and monetization, and whether any account sits outside the budget. Confirm the chart color conflict between screenshot and DESIGN.md, and approve dark theme tokens after a preview. Do not infer bank integration, paid membership or cloud credentials from mock data.

The downstream documentation owner should trace each proposed requirement to evidence, an explicit user choice or a labeled assumption. Keep research completed and implementation pending as separate statuses.

