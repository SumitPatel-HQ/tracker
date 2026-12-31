# H7 · Cross-Audit Reconciliation & Arithmetic Verification

- **Thread:** H7 · Reconciliation Reviewer
- **Model:** Gemini Helium (via Antigravity)
- **Date:** 30 December 2026
- **Sole Deliverable:** `audit/07-reconciliation.md`
- **Status:** Reconciliation complete · Paper-verified arithmetic only (no app code exists, no Flutter build or runtime tests were executed)

> [!IMPORTANT]
> **Evidence boundary:** Every calculation, test trace (`T01`–`T10`), and edge-case rejection in this document is **paper-verified / proposed**. No production code, database schema, package lockfile, or executed automated test suite exists in `D:\LearningHub\Projects\AndroidIOS_Projects\expencetracker` yet. Do **not** report any test below as an executed app test.

---

## 1. Inputs Reconciled & Commit-Pin Upgrade

| Input | Status | Reference Pin / Note |
|---|---|---|
| [`HELIUM_ORCHESTRATION.md`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/HELIUM_ORCHESTRATION.md) | Read | Wave 1–3 governance |
| [`MINDFUL_SPEND_AUDIT.md`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/MINDFUL_SPEND_AUDIT.md) | Read | Baseline product audit (used default-branch blob prefixes) |
| [`audit/01-cashew-ui.md`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/audit/01-cashew-ui.md) | Read | `jameskokoska/Cashew` @ `9cfbe50c16d95429891d44faf5f2c77a3abdb93b` |
| [`audit/02-cashew-money.md`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/audit/02-cashew-money.md) | Read | `jameskokoska/Cashew` @ `9cfbe50c16d95429891d44faf5f2c77a3abdb93b` (schema v46) |
| [`audit/03-actual-money.md`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/audit/03-actual-money.md) | Read | `actualbudget/actual` @ `4a53775f8c89a9fc1e77ea94d1a5467213394d4e` |
| [`audit/04-charts.md`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/audit/04-charts.md) | Read | `imaNNeo/fl_chart` @ `709fe5789f859680098764fd124abe41b06b3673` (`1.3.2`) |
| [`audit/05-screens.md`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/audit/05-screens.md) | Read | `deisgn_insop/DESIGN.md` + 6 `.png` files |
| [`audit/06-platform.md`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/audit/06-platform.md) | Read | Workspace inventory + official Flutter/Drift/Android docs |

**Note on source pinning:** `MINDFUL_SPEND_AUDIT.md` linked GitHub default branches (`main` / `master`) with blob prefixes. H1–H4 successfully upgraded all code references to immutable commit SHAs. Wave 3 documentation (`RESEARCH.md`, `FINANCIAL_LOGIC.md`, `TECH_STACK.md`) **must** cite the commit-pinned SHAs from H1–H4, not default branch links. Official documentation pages (`actualbudget.org`, `drift.simonbinder.eu`, `developer.android.com`, `docs.flutter.dev`) remain commit-unavailable and should be cited as docs URLs with access date.

---

## 2. Cross-Audit Contradiction Matrix

Every contradiction found between H1–H6, `MINDFUL_SPEND_AUDIT.md`, `DESIGN.md`, and the PNG screenshots is logged below with its resolution, decision owner, and impact.

| # | Topic | Conflicting Positions | Resolution / Alternatives | Owner | Impact |
|---|---|---|---|---|---|
| **C01** | **Remainder distribution algorithm** | `MINDFUL_SPEND_AUDIT.md` §4 & H3 proposal: **Hamilton (largest-remainder)** with stable-order tie-breaking. `actualbudget/actual` source (H3 F02): **`Math.floor` + round-robin `±1`** starting at index `0` (signed outflows yield `-3333, -3333, -3334` for `-10000`). Manual UI: **`Assign remainder`** button. | **V1.0:** Ship **manual entry + `Assign remainder`** (single row) + optional **`Split evenly`** on **positive minor units** (`3334, 3333, 3333` in stable row order). **V1.5 (if proportional split is added for tax/discount):** Use **Hamilton largest-remainder** with stable-order tie-breaking — explicitly **reject** copying Actual’s round-robin `±1` loop. | Resolved (pending Sumit sign-off for V1.5) | Prevents unfair cent/paisa skew and avoids sign-inversion surprise between negative outflows and positive allocations. |
| **C02** | **SQLite encryption library in Drift** | `MINDFUL_SPEND_AUDIT.md` §6 leaves encryption open ("maintained encrypted SQLite build"). Legacy guides cite `sqlcipher_flutter_libs`. H6 finds `sqlite3_flutter_libs` (`0.6.0+eol`) and `sqlcipher_flutter_libs` (`0.7.0+eol`) are **EOL** for `sqlite3` v3.x. | **Adopt `sqlite3` v3.x build hooks (`source: sqlite3mc`)** as the primary candidate. **Fallback if Windows→Android hook build fails in Stage 0:** Document exact error and evaluate pinning older `sqlite3` v2.x line temporarily. **Never** ship unencrypted SQLite while claiming encryption at rest. | Stage 0 engineering gate (Sumit / Astra) | High — blocks real user data entry until proven on Galaxy A16. |
| **C03** | **`DESIGN.md` frontmatter vs prose vs PNG hex colors** | **Frontmatter:** canvas `#f4fcf0`, primary `#4d6450`, container `#8fa891`, secondary `#7e5700`, amber fill `#ffc255`, ink `#161d17`/`#434842`, error `#ba1a1a`. **Prose:** canvas `#F4F1EA` (warm beige), primary `#8FA891`, amber `#D9A036`, ink `#242B24`. **PNGs:** pale mint canvas (~`#f4fcf0`), `#ffc255` used directly as **text** (`1.53:1` WCAG fail!), **off-palette blue toggle checkmarks** in `aetting.png`. | **Adopt frontmatter hex ramp** as canonical light theme (`#f4fcf0`, `#4d6450`, `#7e5700`, `#161d17`, `#434842`, `#ba1a1a`). Reserve `#8fa891` and `#ffc255` strictly for **fills with dark ink** (`#161d17`). **Ban** `#ffc255` and `#D9A036` as text on light surfaces. **Reject** stock blue toggles in Settings; map switches to M3 `primary` (`#4d6450`) / `on-primary` (`#ffffff`). | Resolved (standard WCAG fix); Wave 3 updates `DESIGN_SYSTEM.md` | High — fixes critical `1.53:1` hero contrast failure and brand inconsistency. |
| **C04** | **Insights line chart stroke color** | `DESIGN.md` prose: *"Sage lines with Amber 'glow' points."* `insight.png`: **solid amber/yellow line** with white-filled amber dot. H4 recommends Sage `#4D6450` + Amber `#FFC255` peak dot. H5 flags as open decision. | **Option A (Recommended):** Sage `#4D6450` stroke + soft `#8FA891` translucent fill + Amber `#FFC255` peak/selected dot with `#7E5700` border (high contrast, matches `DESIGN.md` prose). **Option B:** Darker Amber `#7E5700` stroke + `#FFC255` glow fill. **Rejected:** Thin `#FFC255` line on `#F4FCF0` (`1.53:1`). | **Sumit** | Medium — visual identity only; no functional blocker. |
| **C05** | **Dark mode tokens** | `DESIGN.md` frontmatter has **zero** dark tokens; prose mentions only `#242B24` and vague *"Elevated Charcoal"*. Zero dark-mode PNGs exist. H5 proposes candidate ramp (`#141914` / `#1D241E` / `#242B24` / `#2E372F`). | Do **not** lock final dark-mode hex values in Wave 3 without preview. Mark dark-mode palette as **candidate pending preview approval** before Stage 3. | **Sumit** | Low for Stage 1–2 (light theme first); blocks Stage 3 dark theme polish. |
| **C06** | **Budget progress colors & status at 92–95%** | `screen.png`: `Housing` at **92% used** is solid dark sage labeled `Expected`; `Entertainment` at **95% used** is amber→red gradient labeled `Nearing Limit`. H5 flags inconsistency and notes `75%` vs `80%` threshold copy mismatch. | **Standardize status bands driven by user threshold `T` (default `80%`):** `< T` → sage fill (`On Track`); `T..99%` → amber fill + `#7E5700` text & icon (`Nearing Limit`); `>= 100%` → error red fill + `#BA1A1A` text & icon (`Over Budget`). Optional `Fixed` pill on recurring categories **never** suppresses threshold status. | **Sumit** (confirm `T = 80%` default and whether fixed bills show warning tone) | Medium — eliminates deceptive green bar at 92%. |
| **C07** | **Reference file extensions & missing mockups** | `MINDFUL_SPEND_AUDIT.md` references `.webp` files and 8+ visual inputs. Actual `deisgn_insop/` contains **6 `.png` files** (including typo `aetting.png` and space in `quick add.png`). **Missing:** 7-screen overview, floating One UI nav reference, Profile/Tools, Split Editor, Linked Refund, Dark Mode, Onboarding, Backup/Restore. | Wave 3 docs must reference the **exact `.png` filenames** on disk. Do **not** fabricate pixel descriptions of missing images. Build missing screens directly from H5 specifications + `DESIGN_SYSTEM.md`, or request new mockups from Sumit before Stage 2/3. | Resolved (documentation fix); **Sumit** chooses whether to supply new mockups | Blocks pixel-exact layout parity claims for missing screens only; does not block data/ledger work. |
| **C08** | **Subcategories (2-level hierarchy) vs flat categories + tags + splits in V1.0** | `MINDFUL_SPEND_AUDIT.md` §4 allows optional `parent` on Category. H2 notes Cashew uses 2-level `mainCategoryPk` **instead of** multi-category splits. H1 notes subcategory sheet adds a modal hop unless inline. H1 asks whether V1.0 needs subcategories at all. | **V1.0:** Use **flat categories + optional tags + native multi-category split receipts** (keep nullable `parent_id` column in schema for future grouping compatibility, but hide nested subcategory pickers in Quick Add to keep entry calm and single-tap). Re-evaluate 2-level hierarchy UI in V1.5 based on beta feedback. | **Sumit** (confirm flat-first UI in V1.0) | Reduces Quick Add modal depth and solo-dev scope. |
| **C09** | **`fl_chart` `preventCurveOverShooting`, `Semantics` & tooltips** | `MINDFUL_SPEND_AUDIT.md` §5 implies `preventCurveOverShooting` safely protects peaks. H4 proves from `line_chart_painter.dart#L632-L659`: it is a **signed-delta heuristic** (not true monotone cubic interpolation), tooltip defaults to `fitInsideHorizontally/Vertically: false` + `maxContentWidth: 120`, and **zero `Semantics` nodes** exist in the 6 inspected chart files. | **Adopt H4 hard rules:** Always pass explicit finite `minX/maxX/minY/maxY` with `15%` headroom; enable `preventCurveOverShooting: true` with `curveSmoothness: 0.25` **plus straight-segment fallback (`isCurved: false`)** on spikes/refund crossings; set `fitInsideHorizontally: true`, `fitInsideVertically: true`, `maxContentWidth: 160–200`; disable `showTitle` on ring slices; add explicit Flutter `Semantics` + accessible `>= 48dp` list rows. | Resolved | High — prevents phantom negative curve dips, clipped tooltips, and TalkBack invisibility. |
| **C10** | **Notifications: `inexactAllowWhileIdle` vs `SCHEDULE_EXACT_ALARM`** | `SCHEDULE_EXACT_ALARM` is restricted on Android 14+ (API 34+) and creates Play Store review friction. H6 recommends `inexactAllowWhileIdle`. | **Default to `AndroidScheduleMode.inexactAllowWhileIdle`** with `NotificationVisibility.private` and deterministic notification IDs derived from `occurrence.id`. App remains 100% functional if `POST_NOTIFICATIONS` is denied. Offer exact alarms only as an explicit user opt-in if proven necessary later. | Resolved (pending Sumit confirmation) | Avoids Play Store permission rejection and unnecessary battery drain. |
| **C11** | **Sample totals across PNG mockups (`$1,240`, `$545`, `$400.50`, USD vs INR)** | Same number (`$1,240`/`$1,240.50`) is monthly spent (`dashboard.png`), monthly remaining (`screen.png`), and weekly spent (`insight.png`). `screen.png` card sum implies `$2,304.50` spent vs `$2,259.50` headline (**`-$45.00` contradiction**, not just an unshown `$500` category as `MINDFUL_SPEND_AUDIT.md` implied!). `insight.png` donut centre `$840` vs headline `$1,240.50` (**`$400.50` gap**) + unlabeled `25%` slice. `dashboard.png` vs `history.png` differ on Artisan Roasters (`$6.50` vs `$5.50`) and Whole Foods. Mockups use USD (`$`); product defaults to INR (`₹`). | **Discard all mockup numbers as test fixtures.** Use **one canonical synthetic INR dataset** (from T01–T08) and **one single reporting query** per period/account scope. Reconcile `positiveSubtotal - credits == netTotal` visibly on Insights. | Resolved | High — eliminates misleading math in docs, tests, and UI. |
| **C12** | **Split persistence: soft error flag vs hard atomic rejection** | Actual (`shared/transactions.ts`, H3 F01) persists unbalanced splits with `SplitTransactionError`. Mindful Spend contract forbids incomplete splits. | **Reject** persisting unbalanced splits. Live remainder is UI-only draft state; DB transaction **atomically rejects** any mismatch (`sum(allocations) != abs(event_amount)`). | Resolved | Guarantees database integrity invariants always hold. |
| **C13** | **Deletion & transfer integrity** | Cashew (H1 F6, H2 F5–F6) allows `"only-current"` delete on transfer legs, uses ±1s `second: 30/31` pairing hack, hard-deletes category transactions, and has **no Undo**. Actual (H3 F04) uses CRDT `tombstone = 1` soft deletes. | **Reject** partial transfer deletion, timestamp pairing, hard category cascades, and CRDT tombstone logs. Model transfers as **1 `Event` + 2 equal & opposite `Posting` rows** committed/voided atomically. Provide **atomic soft-void + Undo snackbar**. Archive referenced accounts/categories. | Resolved | Prevents orphaned money and accidental permanent data loss. |
| **C14** | **Monetary representation & rounding of `% used`** | Cashew stores `real()` IEEE-754 floats (H2 F3). `screen.png` shows `47.50%` truncated to `47%`, `56.25%` → `56%`, `94.83%` → `95%` (inconsistent!). | **Store all money as integer minor units (`int` paise).** For display percentage used, apply **half-up integer rounding** consistently (`47.50% → 48%`, `56.25% → 56%`, `94.83% → 95%`), computed from exact integer arithmetic `(spent * 100 + limit ~/ 2) ~/ limit` (guard `limit == 0` → no percentage). | Resolved | Eliminates float drift and inconsistent budget percentages. |
| **C15** | **`DESIGN.md` card radius & compact padding** | Frontmatter: `lg: 16px`, `xl: 24px`. Prose: `20px` card radius, `24px` side margins & card padding. At `320dp`, `24+24` leaves only `224dp` inside cards. | Explicit token **`cardRadius = 20.0` dp**. Standard widths (`>= 360dp`): `20–24dp` margin/padding. Compact widths (`< 360dp` or `textScale >= 1.3x`): **`16dp` outer margin and `16dp` card padding**. | Resolved | Prevents cramped card content and `RenderFlex` overflow at `320dp`. |
| **C16** | **Navigation chrome & `FLAG_SECURE` default** | PNGs show a docked flat-top bar with overlapping `+` FAB on **all** screens (even Quick Add & Settings) and broken active icons. H6 recommends `FLAG_SECURE` default ON. | Follow Sumit’s selected **One UI floating capsule + detached `+`** on the **4 top-level tabs only** (`Home`, `Budget`, `Insights`, `History`). Hide capsule + `+` on forms, sheets, Settings, Profile, Backup. Default `FLAG_SECURE` **ON** (optionally toggleable with warning). | Resolved (`FLAG_SECURE` toggle confirm by **Sumit**) | Fixes content overlap across all 6 screens and protects task-switcher previews. |

---

## 3. Independent Recalculation of `T01`–`T10` (Paper-Verified)

> All minor-unit arithmetic uses **INR paise** (`₹1.00 = 100` paise; exact integers, zero floating point). **Status of every row: `PAPER-VERIFIED / PROPOSED TEST — NOT EXECUTED`.**

| ID | Scenario | Exact Integer-Paise Arithmetic | Expected Result | Status |
|---|---|---|---|---|
| **T01** | ₹2,450.00 split receipt + ₹150.00 same-cycle Household refund | Opening: Bank `1,000,000`, Cash `0`, Limit `800,000`.<br>**Purchase:** `sum([160000, 65000, 20000]) = 245000`. Bank `1000000 - 245000 = 755000`. Remaining `800000 - 245000 = 555000`.<br>**Refund:** Bank `755000 + 15000 = 770000`. Household net `65000 - 15000 = 50000`. Net spend `245000 - 15000 = 230000`. Remaining `800000 - 230000 = 570000`. Income `0`. | Bank `₹7,700.00`, Events `2`, Groceries `₹1,600.00`, Household `₹500.00`, Personal Care `₹200.00`, Net spend `₹2,300.00`, Remaining `₹5,700.00`. | Paper-verified |
| **T02** | ±₹0.01 mismatch, double tap, forced write failure | Target `245000`.<br>• Under: `[160000, 65000, 19999]` → sum `244999`, diff `245000 - 244999 = +1` paisa ≠ `0` → **REJECT**.<br>• Over: `[160000, 65000, 20001]` → sum `245001`, diff `245000 - 245001 = -1` paisa ≠ `0` → **REJECT**.<br>• Valid double tap: same `idempotency_key` committed twice → unique constraint accepts 1st, ignores/returns 2nd → `1` Event, `1` Posting, `3` Allocations.<br>• Forced throw before commit → SQLite rollback → `0` Events, `0` Postings, `0` Allocations. | Invalid sums rejected; valid double tap posts once; failed write leaves zero partial rows. | Paper-verified |
| **T03** | ₹100.00 evenly across 3 lines | Total `10000` paise, `n = 3`.<br>`base = 10000 ~/ 3 = 3333`.<br>`remainder = 10000 % 3 = 1`.<br>Add `+1` to first `remainder` rows in stable row order: `[3334, 3333, 3333]`.<br>Check sum: `3334 + 3333 + 3333 = 10000` paise.<br>*(Note: Using positive allocations avoids Actual’s signed `-3333, -3333, -3334` inversion.)* | Exact `₹33.34 + ₹33.33 + ₹33.33 = ₹100.00`, identical after save/reopen. | Paper-verified |
| **T04** | Transfer ₹500.00 Bank → Cash & repay ₹1,000.00 Credit Card | **Bank→Cash:** Bank `-50000`, Cash `+50000`. Delta owned = `-50000 + 50000 = 0`. Spend `0`, Income `0`.<br>**Card repayment** (assume card liability balance `-100000`): Bank `-100000`, Card `+100000` (`→ 0`). Delta owned = `-100000 + 100000 = 0`. Spend `0`, Income `0`.<br>*(Card purchase itself was spending when posted; repayment is purely an internal transfer.)* | Net owned balances unchanged; zero spending and zero income added. | Paper-verified |
| **T05** | ₹650.00 Household line already refunded ₹150.00 | Original `65000`, already refunded `15000`.<br>`refundable = 65000 - 15000 = 50000` paise.<br>• Attempt `50001`: `50001 > 50000` (over by `1` paisa) → **REJECT**.<br>• Attempt `50000`: `50000 <= 50000` → **ACCEPT** (`refundable` becomes `0`).<br>• Any further attempt (`>= 1` paisa): **REJECT**. | `₹500.01` rejected; `₹500.00` accepted once; line marked fully refunded. | Paper-verified |
| **T06** | Cycle anchored on 31st in leap year (`2024`) | Original anchor = `31`. Half-open `[start, end)` calendar-date intervals:<br>• Cycle 1: `[2024-01-31, 2024-02-29)` (29 days: Jan 31 + Feb 1–28)<br>• Cycle 2: `[2024-02-29, 2024-03-31)` (31 days: Feb 29 + Mar 1–30)<br>• Cycle 3: `[2024-03-31, 2024-04-30)` (30 days: Mar 31 + Apr 1–29)<br>• Cycle 4: `[2024-04-30, 2024-05-31)` (31 days: Apr 30 + May 1–30)<br>Non-leap contrast (`2025`): `[2025-01-31, 2025-02-28)` → `[2025-02-28, 2025-03-31)`. | Feb 29 starts Cycle 2; Mar 31 restores anchor (never drifts to Mar 2 / Mar 28); zero gaps or overlaps. | Paper-verified |
| **T07** | ₹12,000 remaining, ₹3,000 unpaid bill due, 15 days left | Remaining `1200000`, unpaid commitment `300000`, days `15`.<br>• **Before posting:** `max(0, 1200000 - 300000) ~/ 15 = 900000 ~/ 15 = 60000` paise/day (`₹600.00`).<br>• **Immediately after posting on same date:** remaining `1200000 - 300000 = 900000`, unpaid commitment `0`, days `15`. `max(0, 900000 - 0) ~/ 15 = 60000` paise/day (`₹600.00`).<br>• **Floor rule check:** `900001 ~/ 15 = 60000` (remainder `1` dropped, never rounded up). | `₹600.00/day` before **and** immediately after posting; no double reservation. | Paper-verified |
| **T08** | Empty, flat, negative, and very large chart series | • **Empty:** Line `spots=[]` (or `0` for elapsed), `minY=0, maxY=100`; Ring empty state (no fake ring).<br>• **Flat (`50000`/day):** Line `minY=0`, `maxY=625` (1.25× span, no zero-range collapse).<br>• **Negative (`Groceries +160000`, `Household -15000`):** Line shows `-150.00` with `y=0` reference line + straight-segment fallback; Ring plots Groceries only (`160000`, `100%`), credits row `Household -15000`, reconciled net `160000 - 15000 = 145000`.<br>• **Large (`1234567890` paise):** `12345678.90` double (exact in IEEE-754 53-bit up to `₹90,000 Cr`), tooltip `fitInside* = true`, `₹1.2Cr` compact axis tick. | No `NaN`/div-by-zero, no hidden credits, no clipped peaks/tooltips, reconciled totals. | Paper-verified |
| **T09** | Wrong password, broken file, kill during restore | Decrypt & validate occur in `.staging.sqlite` only. AEAD failure, bad header, checksum/FK error, or killed swap leaves `.rollback.sqlite` recoverable on next boot. | Prior live ledger remains readable, intact, and byte-identical. | Paper-verified (device proof pending) |
| **T10** | `320dp` width, large text, keyboard, bottom safe area | Nav geometry: `320 - 16 - 16 - 12 - 64 = 212dp` capsule → `212 / 4 = 53dp/tab >= 48dp` target. Scroll bottom padding: `64 + max(insetBottom, 12) + 24 >= 100dp`. Save bar pinned above IME. | Save reachable, zero clipped merchants/filters, all 4 tabs + `+` labeled & `>= 48dp`. | Paper-verified (widget/device test pending) |

---

## 4. End-to-End Combined Projection Trace (Events A → B → C → D)

### Initial State (Cycle 1, 15 days left including today)
- **Bank Balance:** `₹10,000.00` (`1,000,000` paise — recorded as 1 `opening` event)
- **Cash Balance:** `₹0.00` (`0` paise)
- **Total Owned Balance:** `₹10,000.00` (`1,000,000` paise)
- **Monthly Budget Limit:** `₹8,000.00` (`800,000` paise), Carry = `0`
- **Opening Events Count:** `1` (`opening`, excluded from Income & Spending)

### Variant 1 · All Events Inside Same Cycle (Cycle 1)

| Step | Event Description | Bank (₹) | Cash (₹) | Owned (₹) | Net Spend (₹) | Budget Left (₹) | Unpaid Bill (₹) | Allowance/Day (15d) | Income (₹) | History Row Delta |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|
| **0** | Opening balance | `10,000.00` | `0.00` | `10,000.00` | `0.00` | `8,000.00` | `0.00` | `533.33` | `0.00` | +1 opening row (`₹10,000.00`) |
| **A** | Supermarket purchase `₹2,450.00` (Groceries `1,600`, Household `650`, Personal Care `200`) | `7,550.00` | `0.00` | `7,550.00` | `2,450.00` | `5,550.00` | `0.00` | `370.00` | `0.00` | +1 purchase row (expandable 3 lines) |
| **B1** | Linked refund `₹150.00` vs Household (same cycle) | `7,700.00` | `0.00` | `7,700.00` | `2,300.00` | `5,700.00` | `0.00` | `380.00` | `0.00` | +1 linked refund row (`+₹150.00`, *not income*) |
| **C** | Internal transfer `₹500.00` Bank → Cash | `7,200.00` | `500.00` | `7,700.00` | `2,300.00` | `5,700.00` | `0.00` | `380.00` | `0.00` | +1 transfer row (2 linked postings, no category) |
| **D0** | Schedule `₹3,000.00` bill (unpaid, due in Cycle 1) | `7,200.00` | `500.00` | `7,700.00` | `2,300.00` | `5,700.00` | `3,000.00` | **`180.00`** | `0.00` | 0 posted ledger rows (1 `Occurrence` row) |
| **D1** | Post `₹3,000.00` bill from Bank (same day, category: Bills) | `4,200.00` | `500.00` | `4,700.00` | `5,300.00` | `2,700.00` | **`0.00`** | **`180.00`** | `0.00` | +1 bill purchase row; occurrence linked & cleared |

*Exact integer-paise checks for Step D0 → D1:*
- Step 0: `800000 ~/ 15 = 53333` paise = `₹533.33` (rem `5` dropped).
- Step A: `555000 ~/ 15 = 37000` paise = `₹370.00`.
- Step B1 / C: `570000 ~/ 15 = 38000` paise = `₹380.00`.
- Step D0 (reserved): `(570000 - 300000) ~/ 15 = 270000 ~/ 15 = 18000` paise = **`₹180.00`**.
- Step D1 (posted): `(270000 - 0) ~/ 15 = 270000 ~/ 15 = 18000` paise = **`₹180.00`**.
- **Double-counting check (REJECTED):** If the app failed to clear D0's `300000` reservation when D1 posted, allowance would erroneously collapse to `max(0, 270000 - 300000) ~/ 15 = ₹0.00/day`. Atomic link `occurrence.posted_event_id = eventD.id` inside the posting transaction prevents this.

**Chart projections after Step D1 (Variant 1, same cycle):**
- **Line Chart:** Daily net spending shows `+₹2,450.00` on Event A’s day, `-₹150.00` on Event B1’s day (if different day — triggers `y = 0` reference line & straight-segment fallback), `₹0.00` transfer impact on Event C’s day, and `+₹3,000.00` on Event D1’s day. Future days remain blank.
- **Pie Chart (before D1, net `₹2,300.00`):** Groceries `160000` (`69.57%`), Household `50000` (`21.74%`), Personal Care `20000` (`8.70%`), Credits row: `empty`, Centre: **`₹2,300.00`**.
- **Pie Chart (after D1, net `₹5,300.00`):** Bills `300000` (`56.60%`), Groceries `160000` (`30.19%`), Household `50000` (`9.43%`), Personal Care `20000` (`3.77%`), Credits row: `empty`, Centre: **`₹5,300.00`**.
- **Reconciliation:** `300000 + 160000 + 50000 + 20000 = 530000` paise (`₹5,300.00`). Exact match.

### Variant 2 · Cross-Cycle Refund (Event B2 Posted in Cycle 2)

Suppose Event A, C, and D1 happened in **Cycle 1**, while the linked `₹150.00` Household refund (**Event B2**) is effective in **Cycle 2** (with fresh `₹8,000.00` Cycle 2 limit and **no other Cycle 2 purchases yet**):

| Measure | Cycle 1 (Closed / Unchanged) | Cycle 2 (Refund Effective Here) |
|---|---:|---:|
| Bank / Cash / Owned Balance (cumulative) | Bank `4,050.00`, Cash `500.00`, Owned `4,550.00` | Bank **`4,200.00`**, Cash `500.00`, Owned **`4,700.00`** |
| Groceries | `₹1,600.00` | `₹0.00` |
| Household (net) | `₹650.00` | **`-₹150.00` (credit)** |
| Personal Care | `₹200.00` | `₹0.00` |
| Bills | `₹3,000.00` | `₹0.00` |
| **Net Spending** | **`₹5,450.00`** | **`-₹150.00`** |
| **Budget Remaining** (`₹8,000` cap, carry `0`) | **`₹2,550.00`** | **`₹8,150.00`** (`800000 - (-15000)`) |
| **Income** | `₹0.00` | **`₹0.00`** (refund is not income!) |
| **Pie Chart** | Bills `55.05%`, Groceries `29.36%`, Household `11.93%`, Personal Care `3.67%` (Centre `₹5,450.00`) | **Empty ring state** (no positive slices) + **Credits row:** `Household credit −₹150.00` |
| **Line Chart** | Normal positive days | Refund day plotted at `-₹150.00` with `y = 0` reference line & straight fallback |

*(Note: If Cycle 2 also had `₹1,600.00` in Groceries, the Pie Chart would show Groceries-only at `100%`, centre **`₹1,600.00`** labeled `"Positive subtotal"`, credits row **`Household −₹150.00`**, reconciling cleanly to headline net **`₹1,450.00`**.)*

---

## 5. Adversarial Edge-Case Checks

| # | Attack / Edge Case | Expected System Behaviour | Enforcing Layer |
|---|---|---|---|
| **E01** | **One-paise mismatch** (`₹0.01` under `244999` or over `245001` vs `245000`) | Rejected immediately in UI (`Save` disabled with live diff banner) **and** rejected inside DB write transaction. Zero rows written. | Pure-Dart validator + Drift transaction |
| **E02** | **Rapid double tap / duplicate submit** | UI lock (`isSaving`) disables button on first tap; DB `UNIQUE(idempotency_key)` guarantees repeated submit commits **at most once**. | UI guard + SQLite unique constraint |
| **E03** | **Edit parent split to shrink Household below refunded `₹150.00`** (e.g., `65000 → 14999`) or **delete refunded line** | Hard-rejected inside Edit Split & DB transaction: *"Cannot be less than ₹150.00 already refunded."* Only allowed if linked refund is reduced/voided in the same atomic operation or beforehand. | Domain invariant + Drift transaction |
| **E04** | **Edit linked refund upward beyond remaining refundable cap** (e.g., `15000 → 65001` on `65000` line) | Hard-rejected: `sum(refund_allocations_for_line) <= original_allocation_amount`. | Domain invariant + Drift transaction |
| **E05** | **Cross-cycle refund causing negative net category** (`Household = -₹150.00`) | Accepted! Cycle 1 remains untouched. Cycle 2 never clamps negative to `0` and never passes negative value to `PieChartSectionData`; surfaces negative value explicitly in `Credits` row and Line Chart below `y = 0`. | Reporting query + H4 chart adapter |
| **E06** | **Anchor clamping & expired cycle boundary** (`31` → Feb 29 leap year → Mar 31) | Uses `effective_local_date` (`YYYY-MM-DD`) and half-open `[start, end)` intervals computed from the **original anchor** every month. Midnight DST shifts cannot reclassify a date. An event on `2024-02-29` enters Cycle 2 only, never both. | Pure-Dart cycle calculator |
| **E07** | **Double counting: category caps vs total budget limit** | With `₹8,000` total budget + `₹3,000` Groceries cap + `₹2,000` Household cap, total remaining is computed against **`₹8,000`** (not `₹13,000`). Category caps constrain the **same spending pool**. | Budget reporting query |
| **E08** | **Double counting: parent event + child allocation rows** | Total bank movement sums **`Posting` rows only**. Total spending/category reports sum **`Allocation` rows only**. Never sum `Event.amount + sum(Allocation.amount)`. | Normalized schema (`Event` / `Posting` / `Allocation`) |

---

## 6. Evidence Gap & Blocker Register

Missing evidence is marked as a **blocker ONLY for the specific conclusion or stage that depends on it**.

### 6.1 Blocker Matrix

| Gap / Missing Evidence | Blocker? | Blocks Specifically | Does NOT Block |
|---|---|---|---|
| No Flutter project / SDK build in workspace | **Yes** | Stage 0 exit, verified `pubspec.lock`, any runtime/test pass claim | All Wave 3 Markdown documentation |
| `sqlite3mc` Windows→Android build hook unproven | **Yes** | Real user data entry, encryption-at-rest claims | Ledger design, pure-Dart domain spec, Wave 3 docs |
| No physical-device restore/rollback proof (`T09`) | **Yes** | Public beta release, recovery promises | Stage 0–2 prototype development |
| No merged-manifest no-network inspection | **Yes** | Claiming *"zero outbound traffic"* publicly | Local-only architecture design |
| Missing mockups (floating nav, Profile, Split, Refund, Dark Mode) | **Partial** | Pixel-exact layout sign-off & Stage 3 dark theme | Functional specs (H5 covers flows) |
| No live usability test (20–30 users) | **Yes** | Claiming `<5s` entry or `9/10` unaided split completion | MVP build & beta recruitment |
| No external legacy repo inventory confirmation | **Yes** | Confirming zero migration outside `expencetracker/` | Greenfield architecture inside this workspace |

### 6.2 Classified Knowledge Ledger

- **User Decisions (Confirmed by Sumit)**
  - Sage & Amber visual direction (`DESIGN.md` family)
  - Separate One UI-inspired 4-tab floating navigation capsule (`Home`, `Budget`, `Insights`, `History`) + detached `+`
  - Native multi-category split purchases (1 payment → N categories)
  - Cashew as UI & money reference; Actual Budget as money reference
  - `fl_chart` for charts (single Flutter/Dart runtime, superseding Expo/React Native)
  - User control of data, local-first privacy posture, independent implementation
- **Observed Facts (Pinned Evidence)**
  - `jameskokoska/Cashew` @ `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`: `real()` amounts, no multi-category split table (`billSplitter.dart` is person-split), `second: 30/31` transfer hack, inverted `paid` for debt/credit, `DateTime` month overflow, no financial unit tests, FAB hidden on Settings/utility pages.
  - `actualbudget/actual` @ `4a53775f8c89a9fc1e77ea94d1a5467213394d4e`: integer minor units, `recalculateSplit` emits soft `SplitTransactionError`, `onDistributeRemainder` uses `Math.floor` + round-robin `±1` (not Hamilton), linked transfers clear category in same scope, noon local date parsing + leap validation, 3-pass import deduplication.
  - `imaNNeo/fl_chart` @ `709fe5789f859680098764fd124abe41b06b3673` (`1.3.2`): MIT, Dart `>=3.6.2 <4.0.0`, Flutter `>=3.27.4`, signed-delta `preventCurveOverShooting`, zero `Semantics` in 6 inspected files, `fitInside*` tooltip defaults `false`.
  - Workspace contains zero app code; `deisgn_insop/` contains 6 `.png` files (`aetting.png`, `quick add.png`, etc.) with verified contrast/arithmetic defects.
  - `sqlite3_flutter_libs` (`0.6.0+eol`) and `sqlcipher_flutter_libs` (`0.7.0+eol`) are EOL for `sqlite3` v3.x.
- **Proposed Defaults (Pending Sumit Approval)**
  - Android-first, local-only, no sign-in, no remote analytics, INR default, single currency per ledger
  - Flat categories + tags + multi-category splits in V1.0 (subcategory picker deferred)
  - Threshold default `T = 80%` with standardized `On Track / Nearing Limit / Over Budget` bands
  - Half-up integer `%` rounding
  - `inexactAllowWhileIdle` reminders with `NotificationVisibility.private`
  - `FLAG_SECURE` default ON (user-toggleable with warning)
  - Sage `#4D6450` chart line + Amber `#FFC255` peak marker
  - Straight-segment fallback (`isCurved: false`) on volatile/refund series
  - Encrypted backup via `Argon2id` + `XChaCha20-Poly1305` (or `AES-256-GCM`), staged atomic restore
- **Unresolved Assumptions**
  - Target Android SDK resolution & `sqlite3mc` hook build stability on Sumit’s Windows host
  - Whether Sumit plans iOS later (impacts native build verification)
  - Whether any older data/code exists outside `D:\LearningHub\Projects\AndroidIOS_Projects\expencetracker`
  - Final dark-mode hex palette (needs preview)
  - Monetization / distribution plan (personal vs Play Store public beta)
  - Bell icon destination (local alerts sheet in V1.0 vs hidden until alerts ship)

---

## 7. Proposed Master Feature Classification Seed

Scoped for a **solo developer** to ship a rock-solid, trustworthy V1.0 without feature inflation.

### MVP · V1.0 (Core Trust & Daily Loop)
1. **Local-only setup (Onboarding):** Currency (INR default), cycle anchor day (`1–31`), first account + opening balance (no sign-in).
2. **Encrypted Drift + `sqlite3mc` ledger:** Integer minor units, `Event` / `Posting` / `Allocation` schema, idempotency keys, atomic writes, FK enforcement, `flutter_secure_storage` DEK, `allowBackup="false"`, `FLAG_SECURE`.
3. **Accounts & Flat Categories + Tags:** Manual accounts (Bank, Cash, Card), archive (never hard-delete history), uncategorized bucket.
4. **One UI Navigation Shell:** 4-tab floating capsule (`Home`, `Budget`, `Insights`, `History`) + detached `+` on top-level tabs only.
5. **Quick Add (Single Sheet):** Expense / Income / Transfer, inline keypad, account chip, recent category grid, `More` expander, fixed Save above keyboard, draft preservation.
6. **Split Receipt Editor:** Live remainder, `Assign remainder`, exact-sum enforcement (`±₹0.01` rejected), optional even split, refund floor lock on edit.
7. **Linked Refund Flow:** Refund per original allocation line, refundable cap enforcement, cross-cycle negative credits, not counted as Income.
8. **Internal Transfers:** Atomic 2-leg posting (bank→cash, savings, card repayment), excluded from Spending & Income, no partial deletion.
9. **History, Search & Corrections:** Adaptive rows, date grouping, accessible filters, edit/duplicate/refund/void + **Undo snackbar**.
10. **Budget Cycle & Daily Allowance:** Half-open clamped cycles (`[start, end)`), total monthly cap, independent per-category caps, standardized threshold alerts, unpaid scheduled bill reservations cleared atomically on posting.
11. **Insights (`fl_chart`):** Spending trend `LineChart` (headroom, zero/negative, straight fallback) + Category ring `PieChart` (positive-only, `Other` slice, credits row, overlay centre, accessible list, drill-down to History).
12. **Data Protection & Recovery (Release Gate):** Biometric/PIN lock (`local_auth`), versioned encrypted backup + staged atomic restore with rollback (`T09`), unencrypted CSV export with warning, Settings & Profile/Local Tools hub, light theme (dark theme after token approval).
13. **Basic Local Reminders:** Scheduled bill & daily review notifications (`inexactAllowWhileIdle`, private visibility, permission-denial safe).

### Advanced Improvements · V1.5 (Post-Beta Friction Polish)
- **Proportional remainder split** (Hamilton largest-remainder with stable-order tie-breaking for tax/discount).
- **2-level Category hierarchy UI** (enable nested subcategory grouping if beta users request it).
- **Optional per-category rollover / carryover** (explicit opt-in, tracking-mode style — never mandatory envelope budgeting).
- **Merchant suggestions & Quick templates** (non-destructive category pre-fill only).
- **CSV import with 3-pass deduplication** (Actual’s `imported_id` → `±7d` fuzzy+payee → `±7d` fuzzy + mandatory preview).
- **Home screen widgets** & **Calendar view** of bills/spending.
- **Equal-elapsed-period comparisons & savings rate** (with zero-baseline guards).
- **Statement reconciliation locks** (`cleared` / `reconciled` flags once imports exist).

### Advanced Features · V2.0+ (Requires Separate Review)
- Off-budget / tracking & investment accounts (activates Actual’s boundary-crossing transfer rules).
- Multi-currency ledger & FX conversion.
- Savings goals / sinking-fund milestones & debt/loan tracking.
- Credit card billing-cycle statements, interest/fee workflows & subscription hub.
- Notification/SMS capture, receipt OCR, voice entry (new privacy/permission audit required).
- Cloud sync, shared household budgets, Pro tier / monetization (new security/backend review required).
