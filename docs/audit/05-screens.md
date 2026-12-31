# H5 · User Design and Flows Audit

- **Thread:** H5 · User design and flows
- **Model:** Gemini Helium (Antigravity)
- **Status:** Completed static visual & specification audit (no app executed, no UI code written)
- **Date:** 2026-12-30
- **Sole Deliverable:** `audit/05-screens.md`

## 1. Sources Inspected & Evidence Boundary

### Local project inputs inspected
- [`HELIUM_ORCHESTRATION.md`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/HELIUM_ORCHESTRATION.md)
- [`MINDFUL_SPEND_AUDIT.md`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/MINDFUL_SPEND_AUDIT.md)
- [`deisgn_insop/DESIGN.md`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/deisgn_insop/DESIGN.md)
- Six high-resolution PNG screenshots in `deisgn_insop/`:
  - [`dashboard.png`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/deisgn_insop/dashboard.png) (64,683 bytes)
  - [`history.png`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/deisgn_insop/history.png) (67,601 bytes)
  - [`screen.png`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/deisgn_insop/screen.png) (Budget, 93,366 bytes)
  - [`quick add.png`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/deisgn_insop/quick%20add.png) (40,915 bytes)
  - [`aetting.png`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/deisgn_insop/aetting.png) (Settings — typo in filename, 80,877 bytes)
  - [`insight.png`](file:///D:/LearningHub/Projects/AndroidIOS_Projects/expencetracker/deisgn_insop/insight.png) (Insights, 109,035 bytes)

### Evidence boundary
All visual findings come strictly from inspecting the 6 PNG files and `DESIGN.md` above. No interactive prototype, live Flutter app, TalkBack session, or physical Android device (e.g., Galaxy A16) was executed in this audit. Contrast ratios were computed directly from the hex values using the WCAG 2.1 relative luminance formula. Proposed behaviors are explicitly labeled as proposals.

---

## 2. Inventory of Supplied vs. Missing References

> [!WARNING]
> Several visual references referenced in `MINDFUL_SPEND_AUDIT.md` and `HELIUM_ORCHESTRATION.md` are **NOT present** in `deisgn_insop/`. Do not invent or assume pixel layouts for them.

| Reference Item | Status in `deisgn_insop/` | Notes |
|---|---|---|
| `dashboard.png` | **Present** | Audit doc refers to `.webp`; workspace contains `.png`. |
| `history.png` | **Present** | Audit doc refers to `.webp`; workspace contains `.png`. |
| `screen.png` (Budget) | **Present** | Audit doc refers to `.webp`; workspace contains `.png`. |
| `quick add.png` | **Present** | Filename contains a space; audit doc refers to `.webp`. |
| `aetting.png` (Settings) | **Present** | Typo for "settings"; audit doc refers to `.webp`. |
| `insight.png` (Insights) | **Present** | Audit doc refers to `.webp`; workspace contains `.png`. |
| `DESIGN.md` | **Present** | Contains conflicting YAML frontmatter and prose sections. |
| Original seven-screen overview image | **Missing** | Referenced in audit; not in directory. |
| Separate One UI-inspired floating navigation reference image | **Missing** | Referenced in audit; all 6 PNGs show a flat-top full-width docked bar instead of a floating capsule. |
| Profile / Local Tools standalone close-up | **Missing** | Audit notes "Profile is overview-only"; overview itself is absent here. Only a tiny circular avatar exists on each screen (and each screenshot uses a different portrait image). |
| Split Receipt Editor close-up | **Missing** | Must be designed from financial contract (Section 6). |
| Linked Refund close-up | **Missing** | Must be designed from financial contract (Section 7). |
| Dark Mode close-ups (any screen) | **Missing** | `DESIGN.md` prose mentions `#242B24` and "Elevated Charcoal" with zero concrete elevation/surface/outline hex values. |
| Onboarding / First-run setup close-up | **Missing** | Required for currency, cycle anchor day, opening balance, and local-only notice. |
| Backup & Restore / Export close-up | **Missing** | Required as a release gate for recovery. |

---

## 3. Pixel, Token & Contrast Discrepancy Audit

### 3.1 Color Token Reconciliation

`DESIGN.md` has two conflicting color definitions (YAML frontmatter vs. prose), and the actual PNG screenshots diverge from both.

| Semantic Role | `DESIGN.md` Frontmatter | `DESIGN.md` Prose | Observed in PNG Screenshots | Decision / Proposed Canonical Rule |
|---|---|---|---|---|
| Main canvas / background | `surface` / `background`: `#f4fcf0` | `Surface (Off-White)`: `#F4F1EA` | Cool pale mint-white (matches `#f4fcf0`, **not** warm beige `#F4F1EA`) | **Adopt `#f4fcf0`** (frontmatter) as light canvas; update prose. |
| Elevated card surface | `surface-container-lowest`: `#ffffff` (also `low` `#eef6eb`, `container` `#e9f0e5`) | "Off-White surface" | Slightly elevated soft white/pale green cards over `#f4fcf0` | **Adopt tonal ramp** (`#ffffff` / `#eef6eb` / `#e9f0e5`) from frontmatter. |
| Primary brand / active | `primary`: `#4d6450`; `primary-container`: `#8fa891` | `Primary (Sage)`: `#8FA891` | Deep sage `#4d6450`-ish for titles, active filter pill, Housing bar, donut slice, slider thumb. Soft sage `#8fa891`-ish for selected Quick Add tile. | **Adopt `#4d6450`** as `primary` (text/buttons/active icons); reserve `#8fa891` strictly for **container fills with dark ink**, never white text. |
| Secondary / highlight | `secondary`: `#7e5700`; `secondary-container`: `#ffc255` | `Secondary (Amber)`: `#D9A036` | Bright warm amber `#ffc255`-ish for `+` FAB, Insights line chart, donut slice, **and hero money figures** (`$42.50`, `0.00`). | **Split usage:** Use `#ffc255` for fills (`+` FAB with `#161d17` ink, chart highlights) and **`#7e5700`** for amber **text/icons on light surfaces**. Ban `#ffc255` as text on `#f4fcf0`. |
| Body text / ink | `on-surface`: `#161d17`; `on-surface-variant`: `#434842` | `Text (Charcoal-Green)`: `#242B24` | Near-black charcoal green for titles/amounts, muted gray-green for metadata. | **Adopt `#161d17` / `#434842`** (frontmatter); archive `#242B24` only as a dark-mode base candidate pending approval. |
| Error / alert | `error`: `#ba1a1a`; `error-container`: `#ffdad6`; `on-error-container`: `#93000a` | Not mentioned | Red text/icon/bar on Entertainment (`$15.50`, `Nearing Limit`, red gradient bar) and Shopping callout card (`+$120`). | **Adopt frontmatter `error` family** with mandatory icon + text label (never color alone). |
| Settings active toggle thumb | Not defined | Not defined | **Off-palette stock blue checkmark thumb** (approx. `#2563EB`) on dark sage track (`aetting.png` → Biometric Lock, Daily Review). | **Reject stock blue.** Replace with Material 3 Switch mapped to `primary` (`#4d6450`) track and `on-primary` (`#ffffff`) thumb/icon (or `secondary-container` check). |
| Insights line chart stroke | Not defined | "Sage lines with Amber 'glow' points" | **Solid amber/yellow line** with white-filled amber ring marker (`insight.png`). | **Open decision for Sumit:** Prefer `primary` (`#4d6450`) sage stroke with `secondary-container` (`#ffc255`) peak/selected dot per `DESIGN.md` prose, **or** keep amber stroke using a darker accessible stroke/fill. Do not ship `#ffc255` thin line on `#f4fcf0` (1.53:1). |
| Budget progress bars | Not defined | "Gradient from Sage to Amber" | **Inconsistent across 4 cards (`screen.png`):** Food (56%) & Transport (47%) = sage→amber gradient; Housing (92%) = **solid dark sage** (`Expected`); Entertainment (95%) = **amber→red gradient** (`Nearing Limit`). | **Standardize thresholds:** `< threshold` (default 75% or user setting) → sage/primary fill (`On Track`); `threshold..99%` → amber fill with dark-amber label + icon (`Nearing Limit`); `>= 100%` → error/red fill + text (`Over Budget`). Allow optional "Fixed/Expected" badge on recurring bills **without** hiding high usage. |
| Dark mode palette | **Absent** | Base `#242B24`, vague "Elevated Charcoal" | No screenshots exist. | **Do not invent final dark tokens yet.** Propose tonal dark surface candidates (`#141914` / `#1D241E` / `#242B24` / `#2E372F`) for preview approval before coding dark theme. |

### 3.2 Verified WCAG 2.1 Contrast Audit

| Foreground / Background Pair | Ratio | WCAG AA Normal (4.5:1) | WCAG AA Large / UI (3.0:1) | Verdict |
|---|---:|---|---|---|
| `#161d17` (`on-surface`) on `#f4fcf0` (`surface`) | **16.39:1** | Pass | Pass | Safe everywhere |
| `#434842` (`on-surface-variant`) on `#f4fcf0` | **8.92:1** | Pass | Pass | Safe for metadata |
| `#4d6450` (`primary`) on `#f4fcf0` | **6.15:1** | Pass | Pass | Safe for titles/links |
| `#ffffff` (`on-primary`) on `#4d6450` | **6.45:1** | Pass | Pass | Safe for primary buttons/chips |
| `#8fa891` (`primary-container`) on `#f4fcf0` | **2.45:1** | Fail | Fail | Decorative/border fill only |
| `#ffffff` on `#8fa891` | **2.57:1** | Fail | Fail | **Never use white text on soft sage** |
| `#161d17` on `#8fa891` | **6.69:1** | Pass | Pass | Safe for selected Quick Add tiles |
| `#ffc255` (`secondary-container`) on `#f4fcf0` | **1.53:1** | **Fail** | **Fail** | **Blocks `$42.50` hero & `0.00` Quick Add** |
| `#D9A036` (prose Amber) on `#f4fcf0` / `#F4F1EA` | **2.22:1 / 2.06:1** | **Fail** | **Fail** | **Do not use as text on light canvas** |
| `#7e5700` (`secondary`) on `#f4fcf0` | **6.16:1** | Pass | Pass | **Use this for amber text on light canvas** |
| `#734f00` (`on-secondary-container`) on `#ffc255` | **4.60:1** | Pass | Pass | Borderline; safe for icons/bold labels |
| `#161d17` on `#ffc255` | **10.72:1** | Pass | Pass | **Ideal for `+` FAB icon** |
| `#ba1a1a` (`error`) on `#f4fcf0` | **6.16:1** | Pass | Pass | Safe for alert text/icons |
| `#93000a` on `#ffdad6` (`error-container`) | **7.24:1** | Pass | Pass | Safe for error banners/chips |
| `#ffc255` on `#242B24` (dark candidate) | **9.06:1** | Pass | Pass | Strong dark-mode focal accent |
| `#8fa891` on `#242B24` (dark candidate) | **5.66:1** | Pass | Pass | Safe dark-mode sage accent |

### 3.3 Typography, Shape & Spacing Discrepancies

- **Font families:** Frontmatter defines both `Manrope` (`display-lg` 48/56 w800, `display-md` 36/44 w700, `headline-sm` 24/32 w600, `headline-sm-mobile` 20/28 w600, `body-lg` 18/28, `body-md` 16/24) and `Hanken Grotesk` (`label-md` 14/20 w600, `label-sm` 12/16 w500). Prose mentions only `Manrope`. **Decision:** Ship both bundled locally (no runtime CDN fetch, offline-first) and map directly to Flutter `TextTheme` with scalable `sp` units (no fixed pixel clipping).
- **Card radius:** Frontmatter defines `lg: 1rem` (16px) and `xl: 1.5rem` (24px). Prose mandates `20px`. **Decision:** Add explicit `cardRadius = 20.0` token (dp).
- **Spacing & compact width:** Prose prescribes `24px` side margins and `24px` card padding with `40px` vertical stacks. At `320dp` width, `24dp` side margins + `24dp` card padding leaves only `224dp` of inner card width—too tight for large INR values and merchant names. **Decision:** Use `16dp` outer horizontal margin on compact widths (`< 360dp`) and `16dp` card padding when width `< 360dp` or text scale `>= 1.3x`.
- **Progress bar height:** Prose specifies `12px` rounded ends. Screenshots match ~12dp visually. Maintain `12dp` height; clamp visual fill to `[0.0, 1.0]` while printing true percentage/overage in text.

---

## 4. Duplicated `+` Actions, Navigation Shell & Conflicting Sample Totals

### 4.1 Resolution of Duplicated `+` FAB & Navigation Shell

All 6 PNG screenshots render a **flat-top docked full-width bottom bar** with a separate floating circular amber `+` button overlapping screen content—**contradicting** the user-selected One UI-inspired separate floating capsule + detached `+` action.

**Observed overlaps caused by the current `+` FAB:**
- `dashboard.png`: Covers the amount (`-$3...`) on the `Whole Foods Market` row.
- `history.png`: Covers the amount on the `OCT 21 / Starlight...` row.
- `screen.png`: Overlaps `47% used` on the `Transport` card.
- `quick add.png`: **Directly covers the right edge of the `Note (Optional)` input box** — and there is no Save button!
- `aetting.png`: **Covers the rightmost scale label** (`100%`?) on the `Budget Threshold Alerts` slider.
- `insight.png`: Overlaps the right corner of the `Shopping` insight callout card.

**Observed broken navigation icons:**
- `dashboard.png`: Active `Home` pill hides/clips the Home icon (only a tiny dot visible).
- `insight.png`: Active `Insights` pill renders with **no icon at all**.

**Canonical Navigation Specification (resolves duplication):**
- **Where the floating capsule + detached `+` appears:** ONLY on the 4 top-level tab destinations: `Home`, `Budget`, `Insights`, `History`.
- **Where the `+` button MUST NOT appear:** `Quick Add`, `Split Editor`, `Linked Refund`, `Transaction Detail / Edit`, `Settings`, `Profile / Local Tools`, `Backup & Restore`, `Onboarding`, and any modal sheet or screen with an open keyboard.
- **Persistent geometry (logical pixels / dp):**
  - Side margins: `16dp` left and right.
  - Gap between capsule and `+` button: `12dp`.
  - Capsule height: `64dp`, radius `32dp` (full pill).
  - Detached `+` button: `64dp × 64dp` (or `56dp` minimum at compact height), rounded square (`20dp` radius) or pill, fill `#ffc255`, icon `#161d17` (`10.72:1`), semantic label `"Add transaction"`.
  - Width math at **`320dp`**: `320 - (16 × 2) - 12 - 64 = 212dp` for 4 tabs → **`53dp` per tab** (passes Android `48dp` minimum touch target!). Keep concise single-word labels (`Home`, `Budget`, `Insights`, `History`) with `maxLines: 1`, slight horizontal padding tightening at `320dp`, and no silent ellipsis.
  - Width math at **`360dp`**: `360 - 32 - 12 - 64 = 252dp` → `63dp` per tab.
  - Bottom offset: `max(systemGestureBottomInset, 12dp)` for gesture nav, or full `system3ButtonNavHeight + 8dp` for 3-button nav.
  - **Scroll clearance:** Every scrollable list on the 4 tab screens MUST apply bottom content padding of `64dp + bottomInset + 24dp` (`>= 100dp` plus system inset) so the final row, amount, and action are always scrollable completely above the capsule and `+`.
- **Top header cleanup:**
  - App brand (`Mindful Spend`) must stay single-line or be replaced with concise screen titles (`Home`, `History`, `Budget`, `Insights`, `Settings`).
  - **Avatar:** Opens `Profile / Local Tools` (consistent placeholder/initials badge—remove inconsistent stock photos).
  - **Bell:** Opens local Alerts/Reminders sheet (budget threshold crossings, upcoming bills due), **or hide** until Alerts exist. Never leave dead chrome.

### 4.2 Complete Reconciliation of Conflicting Sample Totals

The sample data across the 6 screenshots is internally inconsistent and must **never** be used as app fixtures.

#### Cross-screen `$1,240` / `$1,240.50` conflict
| Screen | Label Used | Value Shown | Implied Meaning |
|---|---|---:|---|
| `dashboard.png` | `Monthly Budget` (`$1,240 / $2,000`, `62% spent`) | `$1,240` | **Spent** out of `$2,000` limit (`$760` remaining) |
| `screen.png` (Budget) | `Total Remaining Budget` (`of $3,500`) | `$1,240.50` | **Remaining** out of `$3,500` limit (`$2,259.50` spent) |
| `insight.png` (Insights) | `Total Spent` (`This Week`) | `$1,240.50` | **Total Spent** in the current week |

The exact same number (`1,240` / `1,240.50`) is simultaneously **monthly spent**, **monthly remaining**, and **weekly spent**!

#### `screen.png` (Budget) arithmetic gap: `$545.00` remaining / `$500.00` limit / `-$45.00` spent contradiction
| Category Card | Limit | Remaining Shown | Implied Spent (`Limit - Remaining`) | Displayed % Used | Exact % Used |
|---|---:|---:|---:|---:|---:|
| Food & Dining | `$800.00` | `$350.00` | `$450.00` | `56%` | `56.25%` |
| Housing | `$1,500.00` | `$120.00` | `$1,380.00` | `92%` | `92.00%` |
| Entertainment | `$300.00` | `$15.50` | `$284.50` | `95%` | `94.83%` |
| Transport | `$400.00` | `$210.00` | `$190.00` | `47%` | **`47.50%`** (truncated, not rounded) |
| **Sum of visible 4 cards** | **`$3,000.00`** | **`$695.50`** | **`$2,304.50`** | — | — |
| **Headline on `screen.png`** | **`$3,500.00`** | **`$1,240.50`** | **`$2,259.50`** | — | — |
| **Unexplained Variance** | **`+$500.00`** | **`+$545.00`** | **`-$45.00`** | — | — |

**Conclusion:** Simply claiming "there is an unshown `$500` category" does **NOT** reconcile `screen.png`, because visible spending (`$2,304.50`) already **exceeds** the headline implied spending (`$2,259.50`) by `$45.00`. In the real app, **one single ledger query** must compute category caps, unallocated budget headroom, uncategorized spending, and total remaining so `sum(category_limits) + unallocated = total_limit` and `sum(all_category_net_spend) = total_net_spend`. Also fix rounding consistency (round half-up or specify exact rule in `FINANCIAL_LOGIC.md`).

#### `insight.png` (Insights) arithmetic gap: `$400.50` + unlabeled `25%` slice
- Headline `Total Spent`: **`$1,240.50`**
- Donut ring centre `Total`: **`$840`**
- **Unexplained gap:** `$1,240.50 - $840.00 = $400.50`!
- Donut legend: `Groceries 45%` (`$378.00` of `$840`) + `Dining 30%` (`$252.00` of `$840`) = **`75%`** (`$630.00`).
- **Missing legend entry:** The pale gray ring slice represents the remaining **`25%`** (`$210.00` of `$840`), with zero label!
- **Required rule:** The donut ring centre MUST show the **exact sum of positive category slices shown** (plus an `Other` bucket summing all remaining positive categories so percentages total `100%`). If net-negative refund credits exist in any category, exclude them from the ring and list them explicitly beneath as `Credits / Refunds: -₹X` so `(ring subtotal) - (credits) == headline net spent`.

#### `dashboard.png` vs. `history.png` row mismatches
- **Artisan Roasters:** `dashboard.png` shows `Today, 8:45 AM`, `-$6.50`. `history.png` shows `TODAY, OCT 24`, `Food & Dining • 08:45 AM`, `-$5.50` (**`$1.00` mismatch**).
- **Whole Foods Market:** `dashboard.png` shows `Yesterday, 6:30 PM`, `-$3...` (covered by `+`). `history.png` shows `TODAY, OCT 24`, `Groceries • 02:15 PM`, `-$84.20` (different day, time, and amount).
- **Currency conflict:** All 6 screenshots and `aetting.png` show `USD ($)`, while the product contract defaults to **INR (`₹`)** with Indian digit grouping (`₹1,23,45,678.90`).

---

## 5. Complete Screen-State Matrix

Covers all **7 named screens** + **4 missing flows** across all required edge cases.

### 5.1 Core Layout & Defect Baseline per Screen

| # | Screen | Observed Defects in PNG / Reference | Required Primary Purpose & Layout |
|---|---|---|---|
| 1 | **Dashboard (Home)** | Wrapping brand/title; hero label crowds `$42.50` (1.53:1 contrast); `Recent Activity` clipped by card; merchant collides with timestamp; `View All` wraps; `+` hides amount; missing active Home icon. | Header (`Home`, avatar, optional bell). Hero: `Today's Spend` (accessible `#161d17` or `#7e5700` ink), account filter chip, privacy hide-amounts toggle. Unified Monthly Budget card (remaining, spent/limit, allowance/day, single query). Recent Activity (3–5 rows) with `View All → History`. |
| 2 | **Quick Add** | Full header visible; `$` floats away from `0.00`; no account, type (Expense/Income/Transfer), date, merchant, split action, keypad, or **Save button**; `+` covers Note field. | Expandable modal sheet (no bottom nav, no `+` FAB). Segmented `Expense / Income / Transfer`. Inline currency + amount (auto-focus custom keypad). Account pill, Recent Categories grid (2×3 or 2×4), `Split receipt` action button. `More` expander (Merchant, Date, Notes, Tags, Repeat). **Fixed Save bar pinned above keyboard.** |
| 3 | **History** | Merchant wraps over timestamp; 4th filter chip clipped (`M...`); missing/misaligned category icons; `+` hides bottom row amount. | Search bar (merchant, title, note, category, amount). Horizontal filter chips (`Period`, `Category`, `Account`, `Type`) + trailing `All filters` button (never silently clipped). Grouped by local calendar date with daily net spend subtotal. Split receipts show 1 row with expandable badge (`3 categories`); refunds show `Linked refund` badge. Row tap opens Detail/Edit/Refund/Duplicate/Void+Undo. |
| 4 | **Budget** | `This Month` & `+12% saved` wrap awkwardly; no Create/Edit budget action; Housing 92% uses dark sage (`Expected`) while Entertainment 95% uses red (`Nearing Limit`); `$545` unexplained gap; truncated 47% vs rounded 56%/95%. | Period switcher (`‹ Oct 2026 ›` + cycle date range) and `Edit / Create` action. Overall Monthly Cap card (Total Remaining, Spent / Limit, Unallocated headroom, Uncategorized bucket if nonzero). Category cap cards with consistent threshold bands, icon+text status labels, remaining/limit, % used. Tap category → filtered History. |
| 5 | **Insights** | Segmented control overflows pill; curve clips off top between Sat–Sun; no Y-axis; amber thin line; `$840` vs `$1,240.50` gap; missing `25%` legend; wrapping `- / $45` and `+ / $120` badges; missing active Insights icon. | Single Period/Account filter matching Budget. `Total Net Spent` card + `fl_chart` `LineChart` (Y-axis labels, headroom padding preventing overshoot clipping, zero/negative baseline support, tap day → History). `Top Categories` card + `fl_chart` `PieChart` (overlay centre total = positive slice sum, explicit `Other` slice, separate `Credits/Refunds` row when negative). Callout cards with non-wrapping delta pills. |
| 6 | **Settings** | Off-palette blue toggles; Dark Mode buried in Security; `+` overlaps alert slider; no numeric slider value; no cycle anchor day, reminder time, lock timeout, backup/restore, CSV export, or reset. | Clean scrollable grouped list (no bottom nav if pushed from Profile, no `+` FAB). Groups: **Appearance** (Theme: System/Light/Dark, Privacy blur/hide amounts), **Ledger & Preferences** (Cycle start day, Start of week, Read-only currency label with explanation), **Security** (Biometric/PIN lock, Lock timeout), **Reminders** (Daily review + time picker, Budget threshold slider + explicit `%` readout), **Data & Privacy** (Backup/Restore, CSV Export, Delete/Reset with double confirmation), **About** (Version, Offline guarantee). |
| 7 | **Profile / Local Tools** | *No close-up in `deisgn_insop/`.* Audit notes overview had Pro subscription, connected banks, and sign-out with no backend. | Local-only hub opened by tapping header Avatar. Sections: **Accounts** (balances, opening balance, archive), **Categories & Tags**, **Scheduled Bills / Recurring**, **Backup & Restore**, **Settings**, **Help / Ledger Rules**. **Hide** Pro, bank sync, and sign-out until real services exist. |
| 8 | **Split Receipt Editor** *(missing flow)* | Absent from screenshots. | Full-screen modal from Quick Add (`Split receipt`) or History edit. Single bank payment header, N editable category allocation rows, live Remainder banner, `Add category`, `Assign remainder`, disabled Save until `remainder == 0`. Full spec in Section 6. |
| 9 | **Linked Refund Flow** *(missing flow)* | Absent from screenshots. | Pushed sheet from Transaction Detail (`Record refund`). Pre-fills original merchant/account/categories, shows refundable balance per original allocation line, prevents over-refunding, supports cross-cycle effective date. Full spec in Section 7. |
| 10 | **Onboarding / Setup** *(missing flow)* | Absent from screenshots. | Max 3 lightweight local steps: (1) Welcome & local-only privacy promise (no login), (2) Currency (default INR `₹`) & Cycle anchor day (1–31), (3) First Account + Opening Balance (skippable to empty ledger). |
| 11 | **Backup & Restore** *(missing flow)* | Absent from screenshots. | Accessible from Profile & Settings. Two tabs/sections: **Create Encrypted Backup** (passphrase entry, strength hint, save via file picker), **Restore from Backup** (pick file, enter passphrase, staged validation preview showing counts/date/net total, explicit atomic replace confirmation with rollback guarantee), **Export CSV** (read-only warning). |

### 5.2 Edge-Case Behaviour Matrix (All 11 Screens)

| Edge Case | Dashboard / Budget / Insights | History | Quick Add / Split Editor / Refund | Settings / Profile / Onboarding / Backup |
|---|---|---|---|---|
| **Long merchant / category names** (e.g., `Sri Venkateswara Supermarket & Household Mart — Indiranagar`) | Category titles: `maxLines: 2`, `ellipsis`, never collide with right-aligned amount (`Expanded` + `Flexible`). Hero chips ellipsize cleanly. | Row grows vertically (`minHeight: 68dp`, adaptive height); merchant wraps up to 2 lines cleanly above timestamp (`Column`, never `Stack`). Full name shown in Detail. | Category chips/pickers: 2-line wrap or horizontal scroll with tooltip/title in picker sheet. Merchant input scrolls horizontally/wraps cleanly. | ListTile titles wrap to 2 lines; trailing values (`ConstrainedBox` max 45% width) never push label off-screen. |
| **Large INR values** (`₹1,23,45,678.90`, Indian lakh/crore grouping) | Hero amount uses `FittedBox(fit: BoxFit.scaleDown)` with minimum readable size (`24sp`) and tabular figures (`fontFeatures: [FontFeature.tabularFigures()]`). Card rows switch amount above/below label if width `< 320dp` or combined width overflows. | Amount stays right-aligned, single-line, tabular digits; merchant column shrinks first (`Expanded`), then row stacks gracefully if needed. | Keypad accepts up to `₹99,99,99,999.99` (11 integer + 2 decimal digits) without clipping; currency symbol stays inline left of digits (`Row` with `Baseline` alignment). | Account balance rows use `FittedBox` / trailing wrap; Backup preview sums use tabular Indian grouping. |
| **320dp logical width** | Outer horizontal margin drops `24dp → 16dp`; card padding `24dp → 16dp`. Floating nav gives `53dp` per tab (`212dp` capsule). Budget summary puts `of ₹X,XX,XXX` on second line intentionally. Segmented control uses compact horizontal padding or scrollable chips. | Filter bar scrolls horizontally with `All filters` pinned/reachable. No clipped half-chips without fade/scroll cue. Row height adapts without horizontal overflow (`RenderFlex`). | Split editor row stacks Category dropdown above Amount field at `320dp` so neither truncates! Quick Add category grid stays 3 cols with tighter gap (`8dp`) or 2 cols at `textScale >= 1.5x`. | Dropdowns take full width below label. Slider displays value badge above thumb (`Warn me at: 80%`) so `50%`/`75%`/`100%` never clip. |
| **Keyboard open** | N/A (read-only views; Search on History hides floating nav capsule while IME is visible). | Floating capsule & `+` hide automatically when `viewInsets.bottom > 0`; search results remain scrollable above IME. | **Fixed primary CTA (`Save` / `Save split` / `Record refund`) sits immediately above IME** (`Scaffold(resizeToAvoidBottomInset: true)` + `bottomNavigationBar` inside `SafeArea`). Numeric keypad dismiss button always reachable. | Passphrase inputs in Backup/Restore scroll into view (`SingleChildScrollView` + `Scrollable.ensureVisible`). Primary button stays reachable. |
| **System safe areas (3-button & gesture nav)** | Top padding uses `MediaQuery.padding.top`. Bottom scroll padding = `navHeight (64dp) + max(padding.bottom, 12dp) + 24dp`. Floating capsule sits above gesture bar or 3-button bar, never behind it. | Same as Dashboard; date section headers stick below status bar safely. | Sheets use `useSafeArea: true`, `padding.bottom` added below fixed Save bar so 3-button nav never overlaps Save. | Standard `Scaffold` `SafeArea` bottom padding on scroll content; no floating overlay. |
| **Empty states** | Dashboard: Friendly calm message + single `Record your first expense` CTA (points to Quick Add). Budget: `No budget set for this cycle` + `Set monthly budget` CTA. Insights: Empty state copy + CTA — **never draw a fake donut ring or flat zero curve as "data"**. | No transactions: Calm illustration/icon + `No entries yet`. No search/filter matches: `No matching entries` + `Clear filters` button. | Quick Add with no accounts: Prompt to create/choose a default Cash/Bank account inline. Split with 0 rows impossible (minimum 2 rows to be a split). | Profile Accounts/Schedules empty: Clear `Add account` / `Add bill` CTA. Backup: `No backups created yet` with reminder copy. |
| **Loading / Error states** | Subtle tonal skeleton cards matching final card height (no jarring spinner flash). Query error shows inline calm banner with `Retry` action and preserves prior cached state if present. | Same skeleton rows; error state never wipes search query or filter chips. | Double-tap disabled (`isSaving` lock + idempotency key). Write failure rolls back atomically, keeps draft intact in form, shows actionable snackbar (`Couldn't save. Your entry wasn't changed. Retry`). | Restore error (wrong passphrase / corrupt file / interrupted): Prior ledger stays 100% intact; clear message explains exact failure cause without technical stack traces. |
| **Budget alerts** | Dashboard & Budget card show color + icon + text (`Nearing Limit · 82% used` or `Over Budget by ₹450`). Threshold defaults to user setting (e.g., `75%` or `80%`). **Zero limit shows no percentage.** Negative remaining preserves minus sign (`-₹450 left`). | Filter chip `Over budget` optional; no red spam on ordinary rows. | Saving an expense that crosses threshold triggers non-blocking subtle toast/banner (`Food & Dining crossed 80%`) **after** commit succeeds. | Alert threshold slider (`50%–100%`, step `5%`) shows exact numeric `%` label next to `Warn me at`. |
| **Accessibility (TalkBack, 48dp targets, font scaling 1.0–2.0x)** | All nav items, bell, avatar, chips, cards have `>= 48×48dp` hit areas. Charts expose concise `Semantics` summary + accessible list view below (`Groceries: ₹1,600, 65%`). Text scales smoothly up to `2.0x` via vertical reflow, zero clipped numbers. | Date headers marked `header: true`. Each row announces: `Artisan Roasters, Food & Dining, debit 550 rupees, 8:45 AM, tap for details`. Filter chips announce `selected`/`not selected`. | Amount field announces currency + value. Disabled `Save` announces reason (`Assign remaining ₹150 to save`). All icon-only buttons have tooltips/semantic labels (`Close`, `Delete row`, `Assign remainder`). | Switches use standard `SwitchListTile` (whole row is `>= 48dp` toggle target with single TalkBack focus node). Slider announces exact `%`. |

---

## 6. Interaction Specification: Split Receipt Editor

Solves the core product workflow: *one bank payment divided across N categories without double counting.*

### 6.1 Entry & Exit Points
- **From Quick Add:** User enters payment total (e.g., `₹2,450.00`), taps `Split receipt` button → pushes Split Editor carrying draft `amount`, `account`, `merchant`, `date`, `note`, and initial category (if selected) as Row 1.
- **From History Detail (`Edit split`):** Opens existing posted receipt in Split Editor pre-filled with all current allocation rows and locked metadata regarding any existing linked refunds.

### 6.2 Visual Layout Structure (top to bottom)
1. **Top App Bar:** Back arrow (returns draft to Quick Add, or prompts discard if dirty from History), Title `Split receipt`, overflow/help icon (optional tooltip). **No `+` FAB, no bottom nav capsule.**
2. **Payment Summary Header (read-only anchor, editable via `Change total`):**
   - Shows `Total payment` (`₹2,450.00`), `Account` (`HDFC Bank`), `Merchant` (`DMart Supermarket`), `Date` (`24 Oct 2026`).
   - Explicit calm helper text: *"Recorded as 1 bank payment of ₹2,450.00."* (Never ask for a second payment.)
3. **Live Reconciliation Status Bar (sticky below header):**
   - **Under-allocated (`remainder > 0`):** Amber-tinted container (`#ffdeac` / `#5f4100` ink + alert icon): `₹650.00 left to assign` + inline pill button **`Assign remainder`** (appears next to active/empty row).
   - **Over-allocated (`remainder < 0`):** Error container (`#ffdad6` / `#93000a` ink + error icon): `₹100.00 over payment total`.
   - **Balanced (`remainder == 0`):** Primary-tinted container (`#cfe9d0` / `#0a2010` ink + check icon): `Split matches ₹2,450.00`.
4. **Allocation Rows (`ListView`, N >= 2 rows):**
   - Each row has:
     - Stable row order index (subtle `#1`, `#2` or drag handle if reordering later).
     - Category picker pill (`Groceries`, `Household`, `Personal care`, ...).
     - Positive minor-unit decimal amount input (`₹1,600.00`). No negative amounts allowed here (refunds use Linked Refund flow).
     - Optional per-row short note (collapsed under tap icon to save space).
     - Inline `Assign remainder` chip (shown only when `remainder != 0` and row is focused or `0.00`).
     - Delete row icon button (`48dp` target; disabled/hidden if only 2 rows remain, or collapses back to single-category Quick Add with confirmation).
     - **Refund Lock Badge (edit mode only):** If a row has linked refunds (e.g., `₹150.00 refunded`), show lock chip `Min ₹150.00` below amount and disallow deleting or reducing below `₹150.00`.
   - **At `320dp` width or `fontScale >= 1.3x`:** Category pill stacks cleanly **above** the Amount input so neither clips.
5. **List Actions Footer:**
   - **`+ Add category`** ghost button (appends empty row with `0.00` and focuses category picker).
   - Optional secondary helper action (v1.1 / behind rounding tests per audit): **`Split evenly`** (uses integer division + largest remainder in stable row order: e.g., `₹100.00 / 3` → `33.34`, `33.33`, `33.33`).
6. **Sticky Bottom Save Bar (pinned above keyboard + `padding.bottom`):**
   - Primary pill button: **`Save ₹2,450.00`** (fill `#4d6450`, ink `#ffffff`, height `52dp`).
   - **Disabled when:** `remainder != 0`, any row has `amount <= 0`, any row has missing category, any row violates `amount < refundedAmount`, or `isSaving == true`.
   - Subtle inline reason text right above/below button when disabled (e.g., `Assign remaining ₹200.00 to save`).

### 6.3 Exact Interaction Rules & Guards
- **Back vs. Discard:**
  - From Quick Add: Back preserves the current draft allocations back into Quick Add; tapping `X` / Cancel in Quick Add when dirty opens a confirmation dialog: **`Discard this entry?`** (`Keep editing` / `Discard`).
  - From History Edit: Back when dirty opens **`Discard changes?`** (`Keep editing` / `Discard`). Leaving unchanged pops silently.
- **Edit-after-refund guard (hard invariant):**
  - If Row `i` already has `refunded_minor > 0`:
    - Decreasing Row `i`'s amount below `refunded_minor` is rejected inline: *"Cannot be less than ₹150.00 already refunded."*
    - Deleting Row `i` is blocked: *"Cannot remove a line with a linked refund."*
    - Decreasing total receipt payment below `sum(all_refunded_minor)` is blocked until refunds are adjusted/voided first.
- **Integer minor-unit validation:** All arithmetic in `int` paise (`1050` for `₹10.50`). Reject >2 decimals on INR. Reject `0.01` mismatches.
- **Atomic commit & double-tap protection:** Generate idempotency key per draft session. One Drift DB transaction writes the `Event` + 1 `Posting` + N `Allocation` rows (or updates them on edit). Changing allocations **never** changes the bank `Posting` amount.

```mermaid
flowchart TD
    QA["Quick Add (₹2,450.00)"] -->|"Tap Split receipt"| SE["Split Editor (N ≥ 2 rows)"]
    HD["History Detail (Edit split)"] -->|"Load existing allocations + refund floors"| SE
    SE -->|"Edit row / Add row / Assign remainder"| REC{"remainder == 0 AND all rows valid?"}
    REC -->|"No (e.g. ±₹0.01)"| DIS["Save disabled + live diff banner + reason"]
    DIS --> SE
    REC -->|"Yes"| RF{"Edit violates linked refund floor?"}
    RF -->|"Yes"| ERR["Inline error: Min ₹150.00 refunded"]
    ERR --> SE
    RF -->|"No"| SAVE["Atomic DB write (1 Posting + N Allocations)"]
    SAVE --> DONE["Return to History / Home (refreshed)"]
    SE -->|"Back (dirty, from History)"| CONF{"Discard changes?"}
    CONF -->|"Keep editing"| SE
    CONF -->|"Discard"| EXIT["Pop unchanged"]
```

---

## 7. Interaction Specification: Linked Refund Flow

Solves the return workflow: *refund ₹150 of a ₹650 Household line inside a ₹2,450 split receipt without turning it into fake income.*

### 7.1 Entry Point & Context
- Opened from **Transaction Detail** (for any posted `Expense` event) via **`Record refund`** action button.
- Disabled/hidden when `total_refundable_remaining == 0` (displays calm badge: `Fully refunded`).
- **No `+` FAB, no bottom nav capsule.**

### 7.2 Visual Layout Structure
1. **Top App Bar:** Close `X`, Title `Record refund`.
2. **Original Purchase Reference Card:**
   - Merchant (`DMart Supermarket`), Original Date (`24 Oct 2026`), Original Total (`₹2,450.00`), Refundable Left (`₹2,450.00` or `₹2,300.00` after prior `₹150` refund).
3. **Refund Destination & Date:**
   - **Refund to Account:** Defaults to original payment account (`HDFC Bank`); user may switch (e.g., store refund returned to `Cash`).
   - **Effective Date:** Defaults to `Today`.
     - If effective date is in a **later budget cycle** than the original purchase, display calm info banner: *"This refund will reduce spending in [Next Cycle Name] without changing [Original Cycle Name]."*
4. **Refund Amount Allocation:**
   - **Single-category original purchase:** One clean amount input pre-capped at `refundable_remaining` + `Full refund` shortcut chip.
   - **Split original purchase:** Lists every original allocation row with checkbox/input:
     - e.g. `Groceries` — Original `₹1,600.00` | Refundable `₹1,600.00` | Refund input `[ ₹0.00 ]`
     - e.g. `Household` — Original `₹650.00` | Refundable `₹500.00` *(₹150.00 already refunded)* | Refund input `[ ₹150.00 ]`
     - e.g. `Personal care` — Original `₹200.00` | Refundable `₹200.00` | Refund input `[ ₹0.00 ]`
   - Inline **`Max`** chip per line fills that line's remaining refundable amount.
   - Validation rejects any line where `refund > line_refundable_remaining` (e.g., rejecting `₹500.01` on the Household line after `₹150.00` was already refunded — test `T05`).
5. **Computed Refund Total Summary:** Shows live `Total refund to HDFC Bank: +₹150.00` (labeled as **Refund credit**, **NOT Income**).
6. **Optional Note:** e.g., `Returned unopened detergent`.
7. **Sticky Save Bar:** **`Record refund ₹150.00`** (disabled until `total_refund > 0` and all lines `<= line_refundable_remaining`).

### 7.3 Resulting State & Ledger Effects
- Creates **1 new `Event`** (`kind = refund`, `original_event_id = purchase.id`).
- Creates **1 positive `Posting`** (`+15000` paise) on destination account (raises bank balance `₹7,550 → ₹7,700`).
- Creates **M `Allocation` rows** referencing `original_allocation_id` (reduces `Household` net spending `₹650 → ₹500`, total net spending `₹2,450 → ₹2,300`, remaining budget `₹5,550 → ₹5,700`).
- Does **NOT** add to `Income`.
- **Cross-cycle edge case:** If a category ends up negative in the later cycle due to a late refund (e.g., `Household: -₹150.00 credit`), display it explicitly as a credit row beneath the donut chart and in History rather than hiding or clamping it to zero.
- **Undo / Void:** Voiding a refund atomically restores the original line's refundable balance and reverses the account posting.

```mermaid
flowchart TD
    TD["Transaction Detail (Expense)"] -->|"Tap Record refund"| CHECK{"refundable_remaining > 0?"}
    CHECK -->|"No"| FULL["Show 'Fully refunded' badge"]
    CHECK -->|"Yes"| RF["Linked Refund Sheet"]
    RF -->|"Select account + effective date"| LINES["Enter refund per original allocation line"]
    LINES --> VAL{"total > 0 AND each line ≤ remaining?"}
    VAL -->|"No (e.g. ₹500.01 > ₹500.00)"| ERR["Inline cap error; Save disabled"]
    ERR --> LINES
    VAL -->|"Yes"| SAVE["Atomic DB write (1 refund Event, +1 Posting, M linked Allocations)"]
    SAVE --> RES["Balance +₹150, Category net -₹150, Income unchanged"]
```

---

## 8. Unresolved Questions & Suggested Acceptance Criteria

### Open Decisions Requiring Product Approval (Sumit / H7)
1. **Missing visual references:** Should fresh design mockups be supplied for **One UI floating navigation**, **Profile/Local Tools**, **Split Editor**, **Linked Refund**, and **Dark Mode**, or should Astra build directly from this specification + `DESIGN_SYSTEM.md` tokens?
2. **Insights line chart color:** Resolve `DESIGN.md` prose (**Sage line + Amber dot**) vs. `insight.png` (**Amber line + Amber dot**). Recommendation: Sage `#4d6450` line + Amber `#ffc255` active/peak marker with `#7e5700` border for WCAG contrast.
3. **Dark mode palette:** Approve concrete dark-surface hex tokens before Stage 3 implementation (none exist in `DESIGN.md` or PNGs).
4. **Budget Housing/Fixed bill styling:** Should fixed bills like Rent (`92% used`) still show Amber/Red alert states, or get a distinct calm `Fixed · Expected` style controlled by a per-category flag?
5. **Bell icon destination:** Confirm whether Bell opens a local Alerts sheet (budget threshold crossings + upcoming bills) in v1, or is hidden until reminders ship.
6. **Budget % rounding rule:** Confirm half-up rounding (`47.5% → 48%`) vs. truncation (`47%` seen on `Transport` in `screen.png`) globally for `FINANCIAL_LOGIC.md`.

### Suggested Acceptance Criteria (Mapped to Minimum Regression Set)
- [ ] **AC-01 (No occluded content):** On Dashboard, History, Budget, Insights, Quick Add, and Settings, zero text labels, amounts, inputs, or slider scales are overlapped by the floating capsule or `+` button at `320dp` and `360dp` width (both 3-button and gesture nav). *(T10)*
- [ ] **AC-02 (No duplicate `+`):** `+` appears exclusively on the 4 top-level tab views (`Home`, `Budget`, `Insights`, `History`), never on Quick Add, Split Editor, Linked Refund, Settings, Profile, Onboarding, or Backup/Restore.
- [ ] **AC-03 (Contrast compliance):** Zero `#ffc255` text appears on `#f4fcf0` surfaces; all body, metadata, hero, and amber text pairs achieve `>= 4.5:1` (or `>= 3.0:1` for large text / graphical marks). Stock blue toggles are eliminated.
- [ ] **AC-04 (Single-query reconciliation):** Dashboard, Budget, and Insights show identical net spend/remaining for matching period & account scope. Donut ring centre equals the exact sum of positive slices; percentages total `100%` (with `Other` slice); credits appear explicitly. *(T01, T08)*
- [ ] **AC-05 (Split Editor correctness):** Split Editor rejects `±₹0.01` mismatches, disables Save with clear reason, assigns remainder cleanly, preserves draft on Back, blocks edit/delete below `refunded_minor`, and posts exactly 1 bank `Posting` + N `Allocation` rows atomically. *(T01, T02, T03)*
- [ ] **AC-06 (Linked Refund correctness):** Refund rejects `₹500.01` against a `₹650` line with `₹150` already refunded, accepts `₹500.00` once, increases account balance, reduces category net spending, never adds to Income, and displays cross-cycle negative credits explicitly. *(T01, T05, T08)*
- [ ] **AC-07 (Responsive & accessible):** At `320dp` width with `2.0x` font scaling, `₹1,23,45,678.90`, long merchant names, and open IME keyboard, Save stays reachable above keyboard, zero `RenderFlex` overflows occur, every interactive target is `>= 48×48dp`, and all icons/charts have TalkBack labels + text list equivalents. *(T10)*
