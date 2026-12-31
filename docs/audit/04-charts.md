# H4 · Flutter Charts (`fl_chart`) Audit & Adapter Specification

- **Thread:** H4 · Flutter charts (`fl_chart`)
- **Scope:** `imaNNeo/fl_chart` and `pub.dev/packages/fl_chart` only. No alternative chart library is selected or evaluated.
- **Pinned Git commit inspected:** `709fe5789f859680098764fd124abe41b06b3673` (`main`, committed `2026-12-06T22:30:05Z`: *"fix: Keep the sunbeam titles of a PieChart upright with a startDegreeOffset (#2185)"*)
- **Latest `pub.dev` stable release observed:** `1.3.2` (published `2026-11-27T23:57:39Z`)
- **Evidence boundary:** Static inspection of upstream `fl_chart` source files, tests, examples, and `pub.dev` package metadata. **No Flutter app exists or was built here, no `pubspec.lock` resolution was executed, and no live widget or golden tests were run.** All SDK constraints below are package declarations, not verified application builds.

---

## 1. Package Compatibility & License Snapshot

| Property | Observed value | Source | Verification status |
|---|---|---|---|
| Package name | `fl_chart` | `pubspec.yaml:1` | Observed in source |
| Latest stable version | `1.3.2` | `pubspec.yaml:3`, `pub.dev/api/packages/fl_chart` | Observed in docs/API (not locked in app) |
| License | MIT (`Copyright (c) 2022 Flutter 4 Fun`) | `LICENSE:1-21` | Observed in source |
| Dart SDK constraint | `>=3.6.2 <4.0.0` | `pubspec.yaml:10`, `pub.dev` API | Declared constraint; **unverified in app build** |
| Flutter SDK constraint | `>=3.27.4` | `pubspec.yaml:11`, `pub.dev` API | Declared constraint; **unverified in app build** |
| Runtime dependencies | `flutter` (SDK), `equatable: >=2.1.0 <4.0.0`, `vector_math: ^2.2.0` | `pubspec.yaml:17-21` | Observed in source (lightweight, pure Dart/Flutter, no native plugins or network deps) |

---

## 2. Material Findings Register

All permalinks are pinned to commit `709fe5789f859680098764fd124abe41b06b3673` in `imaNNeo/fl_chart`.

### F4-01 · SDK & License Compatibility (`pubspec.yaml`, `LICENSE`)
- **Repository/Source:** `imaNNeo/fl_chart` (`pubspec.yaml`, `LICENSE`) & `https://pub.dev/packages/fl_chart`
- **Commit/Ref:** `709fe5789f859680098764fd124abe41b06b3673` (`main`) / `pub.dev` release `1.3.2`
- **Permalink:**
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/pubspec.yaml#L1-L21`
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/LICENSE#L1-L21`
- **Line range:** `pubspec.yaml:1-21`, `LICENSE:1-21`
- **Observed behaviour:** Declares `version: 1.3.2`, Dart `>=3.6.2 <4.0.0`, Flutter `>=3.27.4`, MIT license, and only `flutter`, `equatable`, and `vector_math` as runtime dependencies. No platform channels or network permissions are declared.
- **Inference:** Compatible with an offline-first Android Flutter build using any stable Flutter `>=3.27.4` with Dart `<4.0.0`. Compatible with commercial/beta distribution under MIT (include license notice).
- **Proposed decision:** Adopt `fl_chart: 1.3.2` as a candidate pinned version; verify resolution and lockfile commit during Stage 0 SDK setup.
- **Confidence:** High (metadata), Medium (build compatibility until `flutter pub get` + Android build succeed).
- **Proposed test:** Stage 0 smoke build on Windows targeting Android verifying `flutter analyze`, `flutter test`, and generated `pubspec.lock`.

### F4-02 · Default Line Axis Bounds & `double.nan` Sentinel (`line_chart_data.dart`, `line_chart.dart`, `line_chart_helper.dart`)
- **Repository/Source:** `imaNNeo/fl_chart`
- **Commit/Ref:** `709fe5789f859680098764fd124abe41b06b3673`
- **Permalink:**
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/line_chart/line_chart_data.dart#L52-L65`
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/line_chart/line_chart.dart#L97-L110`
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/line_chart/line_chart_helper.dart#L7-L52`
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/test/chart/line_chart/line_chart_helper_test.dart#L47-L110`
- **Line range:** `line_chart_data.dart:52-65`, `line_chart.dart:97-110`, `line_chart_helper.dart:7-52`
- **Observed behaviour:** Omitting `minX`, `maxX`, `minY`, or `maxY` stores `double.nan` internally and delegates to `LineChartHelper.calculateMaxAxisValues`, which returns exact raw data extrema with **zero headroom** (and returns `(0, 0, 0, 0)` when empty or all `FlSpot.nullSpot`). Issue `#2115` regression tests confirm `nullSpot`-only bars alongside valid bars are skipped cleanly.
- **Inference:** Relying on default bounds causes peaks and troughs to touch the chart edge (causing visual peak clipping of stroke width and dots) and collapses zero-range series (e.g., all-zero elapsed days or flat spending) to `minY == maxY`.
- **Proposed decision:** The spending-trend adapter must ALWAYS compute and pass explicit finite `minX`, `maxX`, `minY`, `maxY` with vertical headroom and a safe minimum non-zero span for flat/zero series. Do not rely on `fl_chart`'s auto-bounds.
- **Confidence:** High.
- **Proposed test:** Unit tests on the adapter for empty, all-zero, single-point, flat-positive (`₹500` every day), mixed positive/negative refund, and very-large INR (`₹1,23,45,678.90`) series verifying finite `minY < maxY` and explicit headroom.

### F4-03 · `preventCurveOverShooting` Is a Signed-Delta Heuristic, Not True Monotone Interpolation (`line_chart_painter.dart`)
- **Repository/Source:** `imaNNeo/fl_chart`
- **Commit/Ref:** `709fe5789f859680098764fd124abe41b06b3673`
- **Permalink:**
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/line_chart/line_chart_data.dart#L211-L245`
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/line_chart/line_chart_painter.dart#L632-L659`
- **Line range:** `line_chart_data.dart:211-245`, `line_chart_painter.dart:632-659`
- **Observed behaviour:** When `isCurved: true`, cubic Bézier control points are derived from `((next - previous) / 2) * curveSmoothness` (default `0.35`). With `preventCurveOverShooting: true` (default `false`), the painter zeroes `temp.dy` if `(next - current).dy <= threshold || (current - previous).dy <= threshold` (and similarly for `dx`), using default `preventCurveOvershootingThreshold = 10.0`. Notice the comparison does **not** use `.abs()`, so because canvas Y grows downward, upward spikes (`dy < 0`) always trigger flattening while downward spikes (`dy > threshold`) do not.
- **Inference:** Even with `preventCurveOverShooting: true`, `fl_chart` does **not** guarantee monotone cubic interpolation (e.g., Fritsch–Carlson). Sharp peaks or troughs in daily spending can visually overshoot below zero or above the true maximum, misrepresenting spending or creating phantom negative dips.
- **Proposed decision:**
  1. Enable `preventCurveOverShooting: true` when curved mode is active, with `curveSmoothness: 0.25–0.35`.
  2. Provide a **straight-segment fallback** (`isCurved: false`) controlled by the adapter whenever a series contains high-volatility spikes/reversals or negative-to-positive zero crossings where cubic control points could invent misleading extrema (e.g., a refund day next to a large purchase day).
  3. Revisit visual preference vs `DESIGN.md`'s "smooth or monotone" guidance during golden review.
- **Confidence:** High.
- **Proposed test:** Unit + golden test with a sharp spike `[0, 0, 5000, 0, 0]` and a refund day `[2000, -150, 1800]`, asserting straight-segment fallback activates or curves remain strictly within computed headroom bounds.

### F4-04 · Line Clipping & Tooltip Overflow Behaviour (`line_chart_painter.dart`, `line_chart_data.dart`)
- **Repository/Source:** `imaNNeo/fl_chart`
- **Commit/Ref:** `709fe5789f859680098764fd124abe41b06b3673`
- **Permalink:**
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/line_chart/line_chart_painter.dart#L152-L215`
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/line_chart/line_chart_data.dart#L1090-L1150`
- **Line range:** `line_chart_painter.dart:152-215`, `line_chart_data.dart:1090-1150`
- **Observed behaviour:** `clipData` defaults to `FlClipData.none()`. When clipping is enabled, `clipToBorder` clips strictly to the inner chart border rect. Dots, peaks, and thick strokes near `maxY` clip if headroom is missing. `LineTouchTooltipData` defaults to `fitInsideHorizontally: false` and `fitInsideVertically: false`, and `maxContentWidth: 120`.
- **Inference:** On a 320 dp viewport with large INR labels (e.g., `₹1,23,45,678.90`), default tooltip settings can push the tooltip outside the card or clip the highest peak (matching the clipped peak observed in the Insights mockup).
- **Proposed decision:** Keep `clipData: const FlClipData.none()` only if headroom protects the stroke/dot radius, OR enable `FlClipData.all()` combined with explicit top/bottom headroom (`>= 12%` of span, minimum `dotRadius + strokeWidth` equivalent). Always set `fitInsideHorizontally: true`, `fitInsideVertically: true`, and widen `maxContentWidth` appropriately (e.g., `160–200`) for large INR values.
- **Confidence:** High.
- **Proposed test:** Golden test at 320 logical pixels with maximum point on day 1 and last day plus `₹1,23,45,678.90` tooltip showing no clipping or overflow.

### F4-05 · `PieChart` Zero-Sum Safety vs Unchecked Negative Values (`pie_chart_data.dart`, `pie_chart_painter.dart`)
- **Repository/Source:** `imaNNeo/fl_chart`
- **Commit/Ref:** `709fe5789f859680098764fd124abe41b06b3673`
- **Permalink:**
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/pie_chart/pie_chart_data.dart#L170-L195`
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/pie_chart/pie_chart_painter.dart#L108-L165`
- **Line range:** `pie_chart_data.dart:170-195`, `pie_chart_painter.dart:108-165`
- **Observed behaviour:** `calculateSectionsAngle` guards `sumValue == 0` by returning all `0` angles (avoiding `NaN`/division by zero). `drawSections` skips sections where `section.value == 0`. However, **`PieChartSectionData` does not reject negative `value`**, and `calculateSectionsAngle` computes `360 * (section.value / sumValue)` directly—meaning negative values generate negative sweep angles, and canceling positive/negative categories collapse `sumValue` to `0`.
- **Inference:** Passing net category spending directly to `PieChart` when a prior-cycle refund makes a category net negative will corrupt the ring geometry or silently hide spending.
- **Proposed decision:** The category-ring adapter **strictly enforces `value > 0`** for all `PieChartSectionData` entries. Negative net categories are routed to a separate `credits` list rendered outside the ring, and the ring header/subtitle explicitly reconciles: `Positive categories subtotal − Credits = Net spending`. Zero total data renders a dedicated empty state—never a fake ring.
- **Confidence:** High.
- **Proposed test:** Unit test where Household is `−₹150` (late refund) and Groceries is `₹1,600`: ring contains only Groceries (`100%`), `positiveSubtotalMinor == 160000`, `creditsTotalMinor == 15000`, `netTotalMinor == 145000`, reconciling to headline `₹1,450`.

### F4-06 · Center Space & Touch Interaction Contracts (`pie_chart_data.dart`, `pie_chart_painter.dart`, `pie_chart_sample2.dart`)
- **Repository/Source:** `imaNNeo/fl_chart`
- **Commit/Ref:** `709fe5789f859680098764fd124abe41b06b3673`
- **Permalink:**
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/pie_chart/pie_chart_data.dart#L36-L56`
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/pie_chart/pie_chart_painter.dart#L841-L855`
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/example/lib/presentation/samples/pie/pie_chart_sample2.dart#L30-L50`
- **Line range:** `pie_chart_data.dart:36-56`, `pie_chart_painter.dart:841-855`, `pie_chart_sample2.dart:30-50`
- **Observed behaviour:** `PieChartData.centerSpaceRadius` defaults to `double.infinity` (computed from `(chartSize.shortestSide - (maxRadius * 2)) / 2`). `PieChartData` has no built-in center-label widget slot. Touch callbacks receive `(FlTouchEvent event, PieTouchResponse? response)` and sample code explicitly guards `!event.isInterestedForInteractions || response?.touchedSection == null`.
- **Inference:** Center text must be placed in a Flutter `Stack` overlay sized from `LayoutBuilder` (respecting the inner diameter derived from `centerSpaceRadius`), **not** hacked into a `badgeWidget`. Tap-to-drill-down must filter for `FlTapUpEvent` (or `isInterestedForInteractions` + tap completion) so hover/pan-cancel events do not accidentally navigate to History.
- **Proposed decision:** Compute exact `centerSpaceRadius` and `sectionRadius` from layout constraints in a wrapper widget; overlay center text with `FittedBox(fit: BoxFit.scaleDown)` bounded inside the inner square (`sqrt(2) * centerSpaceRadius` minus padding) so large INR totals and scaled fonts never clip over the ring stroke.
- **Confidence:** High.
- **Proposed test:** Widget + golden test at `320` dp and `1.5x`–`2.0x` text scale with `₹1,23,45,678.90` verifying center overlay never overlaps the ring arc.

### F4-07 · Accessibility: `textScaler` Supported, No Built-in `Semantics` Nodes (`line_chart_painter.dart`, `pie_chart_painter.dart`)
- **Repository/Source:** `imaNNeo/fl_chart`
- **Commit/Ref:** `709fe5789f859680098764fd124abe41b06b3673`
- **Permalink:**
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/line_chart/line_chart_painter.dart#L1128-L1140`
  - `https://github.com/imaNNeo/fl_chart/blob/709fe5789f859680098764fd124abe41b06b3673/lib/src/chart/pie_chart/pie_chart_painter.dart#L817-L830`
- **Line range:** `line_chart_painter.dart:1128-1140`, `pie_chart_painter.dart:817-830`
- **Observed behaviour:** Both painters forward `holder.textScaler` into `TextPainter` when painting tooltips and section titles. In the inspected widget, data, and painter files (`line_chart.dart`, `line_chart_data.dart`, `line_chart_painter.dart`, `pie_chart.dart`, `pie_chart_data.dart`, `pie_chart_painter.dart`), zero `Semantics` or `semanticsBuilder` definitions were found. *(Note: this search covered those six files, not the entire repository.)*
- **Inference:** Canvas-drawn data points, axes, and pie slices are effectively invisible to TalkBack / VoiceOver unless the host app supplies explicit Flutter semantics and an equivalent accessible list. Also, because `TextPainter` scales with `holder.textScaler`, hardcoded `reservedSize` values on axes will clip at large system font sizes.
- **Proposed decision:**
  1. Disable `showTitle: true` on narrow/small ring slices and render all labels in an accessible **equivalent category list** below the ring (each row a `>= 48dp` tappable target that drills down to History).
  2. Wrap the `LineChart` and `PieChart` canvases in `Semantics(label: ..., hint: ...)` with `ExcludeSemantics` on decorative canvas chrome where appropriate, and pair the `LineChart` with an expandable/visible summary table or accessible daily list for screen readers.
  3. Scale axis `reservedSize` using `MediaQuery.textScalerOf(context).scale(...)` (clamped sensibly to preserve chart width at 320 dp).
- **Confidence:** High (for inspected files).
- **Proposed test:** Widget semantics test verifying TalkBack summary label, `>= 48dp` touch targets on category/list rows, and no axis label clipping at `textScale = 1.6`.

---

## 3. Hard Architectural Rule: No Financial Arithmetic in Widget Builders

> **Invariant:** Widget `build()` methods MUST NEVER sum transactions, subtract refunds, compute percentages, round paise, group small categories into `"Other"`, or derive axis min/max bounds.

All numeric aggregation and reconciliation happen in pure-Dart domain/reporting use cases operating strictly in **integer minor units (paise)**. Chart adapters are pure mapping functions that take pre-aggregated immutable integer models and emit display-ready `LineChartData` / `PieChartData` structs. Conversion from `int` minor units to `double` happens **once** at the adapter boundary exclusively for `fl_chart` coordinate plotting.

```text
Drift reporting query (integer paise)
  → Pure-Dart chart model (reconciled totals, credits, Other bucket, headroom)
    → Pure adapter function (buildSpendingTrendLineChartData / buildCategoryRingPieChartData)
      → Flutter chart widget (layout, overlay sizing, semantics, navigation callbacks)
```

---

## 4. Adapter Interface Specifications

### 4.1 Time-Series Spending Trend (`LineChart`)

**Input model (pure Dart, produced by reporting layer in integer minor units):**

```dart
/// Represents one local calendar day inside the active cycle/window.
final class SpendingTrendPoint {
  const SpendingTrendPoint({
    required this.dayIndex,        // 0..N-1 in local calendar order
    required this.localDateIso,    // e.g. "2026-12-03" (used for History drill-down)
    required this.axisLabel,       // e.g. "3" or "3 Dec"
    required this.netSpendMinor,   // Signed integer paise (null => future day, kept blank)
    required this.eventCount,      // Posted events on this date (0 for empty elapsed day)
  });

  final int dayIndex;
  final String localDateIso;
  final String axisLabel;
  final int? netSpendMinor;
  final int eventCount;

  bool get isFuture => netSpendMinor == null;
  bool get isRefundNet => (netSpendMinor ?? 0) < 0;
}

final class SpendingTrendChartModel {
  const SpendingTrendChartModel({
    required this.points,               // Full cycle/window length, ordered by localDate
    required this.totalNetSpendMinor,   // Authoritative headline total (integer paise)
    required this.currencyScale,        // 100 for INR (paise)
    required this.formatCompactAxis,    // e.g. "₹0", "₹1.2k", "₹1.2Cr"
    required this.formatFullTooltip,    // e.g. "₹2,450.00" (Indian grouping)
    required this.useStraightFallback,  // True when volatility/refund crossing risks overshoot
    required this.semanticsSummary,     // Pre-built screen-reader summary
  });

  final List<SpendingTrendPoint> points;
  final int totalNetSpendMinor;
  final int currencyScale;
  final String Function(int minor) formatCompactAxis;
  final String Function(int minor) formatFullTooltip;
  final bool useStraightFallback;
  final String semanticsSummary;
}
```

**Adapter contract & edge-case rules:**

| Condition | Adapter behaviour |
|---|---|
| Empty elapsed day (no events, date ≤ today) | Plotted as `FlSpot(dayIndex, 0.0)`. |
| Future day (date > today) | `netSpendMinor == null` → **omitted from `spots`** (or ended cleanly before future indices) while keeping `maxX = (points.length - 1).toDouble()` so future days remain blank across the x-axis. |
| Negative refund day (`netSpendMinor < 0`) | Plotted at actual negative `y` value (`netSpendMinor / currencyScale`). Include a subtle horizontal `y = 0` reference `HorizontalLine` via `ExtraLinesData` when `minY < 0`. Never clamp negative days to `0`. |
| Zero-range series (all elapsed days `0`, or all equal `c`) | If all `0`: set `minY = 0`, `maxY = 100` (₹100 or currency-scale equivalent minimal span) and show subtle "No spending yet" hint overlay. If flat `c > 0`: set `minY = 0`, `maxY = c * 1.25`. If flat `c < 0`: set `minY = c * 1.25`, `maxY = 0`. |
| Min/max headroom | Let `span = dataMaxY - dataMinY` (always `> 0` after zero-range guard). Add `headroom = span * 0.15` above `dataMaxY` (and below `dataMinY` if `dataMinY < 0`; if `dataMinY >= 0`, anchor `minY = 0`). |
| Overshoot protection & straight-segment fallback | Set `preventCurveOverShooting: true` and `curveSmoothness: 0.25`. Switch `isCurved: false` whenever `model.useStraightFallback` is `true` (e.g., negative refund day adjacent to positive spend, single-day spike `> 3×` median, or `< 3` elapsed points). |
| Very large INR (`₹1,23,45,678.90`) | Pass `1234567890` paise → `12345678.90` double (well within IEEE-754 53-bit precision up to `₹90,000 crore`). Format axis ticks compactly (`₹1.2Cr`) and full tooltip with Indian numbering (`fitInsideHorizontally: true`, `fitInsideVertically: true`). |
| Tap-to-drill-down | Use `LineTouchData.touchCallback`: on `FlTapUpEvent` with a non-empty `lineBarSpots`, look up `model.points[spot.x.round()].localDateIso` and invoke `onSelectDate(localDateIso)` → History filtered to that local date. |
| Visual tokens (`DESIGN.md`) | Line color: Sage `#4D6450` (primary) with soft `#8FA891` translucent area fill below (or above `0` baseline). Focus/active peak dot: Amber `#FFC255` with dark ink stroke `#7E5700` / `#161D17`. *(Open question: confirm final chart colors vs supplied Insights screenshot.)* |

---

### 4.2 Category Donut/Ring Chart (`PieChart`)

**Input model (pure Dart, produced by reporting layer in integer minor units):**

```dart
final class CategoryRingSlice {
  const CategoryRingSlice({
    required this.id,               // Category ID, or "__other__" for grouped tail
    required this.label,            // Display label (e.g. "Groceries", "Other")
    required this.netSpendMinor,    // STRICTLY > 0
    required this.shareBasisPoints, // Pre-computed integer bps (e.g. 6957 = 69.57%)
    required this.colorTokenKey,    // Theme palette key (not raw hardcoded business color)
    required this.drillDownCategoryIds, // Exact category IDs (1 for normal, N for "Other")
  }) : assert(netSpendMinor > 0, 'Pie slices must be strictly positive');

  final String id;
  final String label;
  final int netSpendMinor;
  final int shareBasisPoints;
  final String colorTokenKey;
  final List<String> drillDownCategoryIds;
}

final class CategoryCreditRow {
  const CategoryCreditRow({
    required this.categoryId,
    required this.label,
    required this.creditMinor, // STRICTLY > 0 magnitude of net negative category
  }) : assert(creditMinor > 0);

  final String categoryId;
  final String label;
  final int creditMinor;
}

final class CategoryRingChartModel {
  const CategoryRingChartModel({
    required this.slices,                // Positive-only slices, already grouped ("Other" last)
    required this.credits,               // Categories whose net spend in cycle is negative
    required this.positiveSubtotalMinor, // == sum(slices.netSpendMinor)
    required this.creditsTotalMinor,     // == sum(credits.creditMinor)
    required this.netTotalMinor,         // == positiveSubtotalMinor - creditsTotalMinor
    required this.isSubsetLabel,         // Label center explicitly if showing positive subtotal
    required this.semanticsSummary,      // Pre-built screen-reader summary
  });

  final List<CategoryRingSlice> slices;
  final List<CategoryCreditRow> credits;
  final int positiveSubtotalMinor;
  final int creditsTotalMinor;
  final int netTotalMinor;
  final bool isSubsetLabel;
  final String semanticsSummary;
}
```

**Adapter contract & edge-case rules:**

| Condition | Adapter behaviour |
|---|---|
| Zero / empty positive slices | Do **not** render a fake `PieChart`. Show a calm empty-state card (with `credits` list still rendered below if late refunds exist in this cycle). |
| Negative net category (e.g., Household `−₹150` from late refund) | Excluded from `PieChartData.sections`. Placed in `credits` and rendered as a dedicated credits row directly below the ring. Center label displays `positiveSubtotalMinor` with explicit subtitle `"Positive categories"` so it reconciles visibly: `Positive subtotal − Credits = Net spending`. |
| Small-category `"Other"` grouping | Performed in pure Dart before reaching the adapter (e.g., keep top `5` categories + group any slice `< 3%` / `300 bps` into a single `"Other"` slice, only if `>= 2` small categories exist). Retain `drillDownCategoryIds` so tapping `"Other"` opens History filtered to all grouped categories. |
| Center text overlay | Rendered in a Flutter `Stack` centered over `PieChart`, constrained inside an inner box sized from `centerSpaceRadius` via `LayoutBuilder`, using `FittedBox(fit: BoxFit.scaleDown)`. Never use `PieChartSectionData.badgeWidget` for the center total. |
| Section titles | `showTitle: false` on all slices to avoid overlapping labels on narrow arcs and large font scales. Exact amounts and percentages appear in the **equivalent category list** directly below the ring. |
| Tap-to-drill-down | `PieTouchData.touchCallback` highlights the touched slice on pointer down/tap and fires `onSelectCategories(slice.drillDownCategoryIds)` on confirmed `FlTapUpEvent`. Equivalent list rows (`>= 48dp` height) trigger the exact same callback for accessibility and precision. |
| Reconciliation invariant | `assert(positiveSubtotalMinor == slices.fold(0, (s, x) => s + x.netSpendMinor))` and `assert(netTotalMinor == positiveSubtotalMinor - creditsTotalMinor)`. |

---

## 5. Golden Test Fixtures (T08 Alignment)

These fixtures use synthetic INR data (integer paise) aligned with the audit's `₹2,450` receipt / `₹150` household refund contract and `T08` regression requirements:

| Fixture ID | Input scenario | Expected adapter output & golden check |
|---|---|---|
| `CH-01` | Empty cycle (no events) | Line: elapsed days `0`, future days blank, `minY=0`, `maxY=100`, empty hint. Ring: empty state (no fake ring). |
| `CH-02` | Flat spending (`₹500.00` every elapsed day for 7 days) | Line: `minY=0`, `maxY=625` (no zero-range collapse, no clipped stroke). |
| `CH-03` | Standard receipt + same-cycle refund (`T01`) | Ring: Groceries `₹1,600` (`69.57%`), Household `₹500` (`21.74%`), Personal Care `₹200` (`8.70%`), `credits=[]`, center `₹2,300` (`Net spending`). |
| `CH-04` | Late-cycle negative category (Groceries `₹1,600`, Household `−₹150`) | Line: day with refund drops below `0`, `y=0` reference line visible, straight-segment fallback active. Ring: Groceries-only (`100%`), center `₹1,600` labeled `"Positive subtotal"`, separate credit row `"Household credit −₹150"`, reconciled net `"₹1,450"`. |
| `CH-05` | Small-category grouping (top 5 + 3 slices at `1.2%`, `1.5%`, `2.0%`) | Ring: 6 slices with `"Other"` (`4.7%`) last. Tapping `"Other"` emits all 3 category IDs. |
| `CH-06` | Very large INR (`₹1,23,45,678.90` peak) at `320` dp & `1.6x` text scale | Compact Y-axis ticks (`₹1.2Cr`), no peak clipping, tooltip stays inside chart bounds, ring center text scales down cleanly without touching arc stroke. |
| `CH-07` | High-volatility spike `[0, 0, 5000, 0, 0]` | `useStraightFallback = true` (`isCurved: false`), peak at `5000` has `15%` headroom above, zero overshoot below `0`. |

---

## 6. Unresolved Questions & Open Decisions

1. **Chart color conflict (`DESIGN.md` vs Insights screenshot):** `DESIGN.md` specifies Sage line (`#4D6450` / `#8FA891`) with Amber focus/peaks (`#FFC255` / `#7E5700`). Confirm final series palette for both light and dark modes after dark-mode tokens are approved.
2. **Smooth curve vs straight segments:** Because `fl_chart`'s `preventCurveOverShooting` is a signed-delta heuristic (not true monotone cubic interpolation), confirm whether product prefers straight segments everywhere for financial accuracy or curved lines with straight fallback on volatile/refund series.
3. **`"Other"` threshold:** Proposed default is top 5 categories + `< 3%` tail grouping (minimum 2 small categories). Confirm final threshold during Stage 2 UX review.
4. **SDK lock:** `fl_chart 1.3.2` requires Flutter `>=3.27.4` and Dart `>=3.6.2 <4.0.0`. Confirm the actual stable Flutter SDK installed on Sumit's Windows machine and commit `pubspec.lock` in Stage 0.
5. **No-build disclaimer:** This document specifies interfaces and invariants based on upstream source inspection; runtime verification, `flutter test`, golden image generation, and TalkBack checks remain **pending**.

---

## 7. Suggested Acceptance Criteria

- [ ] `fl_chart: 1.3.2` resolves cleanly in the chosen stable Flutter SDK on Windows targeting Android, with MIT license retained in app license registry.
- [ ] Zero financial arithmetic (summing, refund subtraction, percentage rounding, `"Other"` grouping, min/max calculation) exists inside chart widget `build()` methods.
- [ ] Spending-trend adapter passes explicit finite `minX`, `maxX`, `minY`, `maxY` with headroom, handles zero-range and future-blank days, keeps negative refund days visible with a `y = 0` reference line, and enforces straight-segment fallback when overshoot risk is present.
- [ ] Category-ring adapter rejects non-positive `PieChartSectionData` values, routes negative net categories to a separate credits row, reconciles `positiveSubtotalMinor − creditsTotalMinor == netTotalMinor`, renders center totals via a measured `Stack` overlay, and shows an empty state (never a fake ring) for zero data.
- [ ] Both charts provide explicit Flutter `Semantics` labels, `>= 48dp` tappable equivalent list rows, scaled axis `reservedSize`, and tap-to-drill-down routing to filtered History.
- [ ] Golden fixtures `CH-01` through `CH-07` pass at `320` dp and `1.6x` text scale with no clipping, overflow, or label collision.

---

## 8. Sources Used

- `D:\LearningHub\Projects\AndroidIOS_Projects\expencetracker\HELIUM_ORCHESTRATION.md`
- `D:\LearningHub\Projects\AndroidIOS_Projects\expencetracker\MINDFUL_SPEND_AUDIT.md`
- `D:\LearningHub\Projects\AndroidIOS_Projects\expencetracker\deisgn_insop\DESIGN.md`
- `https://pub.dev/packages/fl_chart` & `https://pub.dev/api/packages/fl_chart` (version `1.3.2`, published `2026-11-27`)
- `imaNNeo/fl_chart` @ `709fe5789f859680098764fd124abe41b06b3673`:
  - `pubspec.yaml`
  - `LICENSE`
  - `lib/src/chart/line_chart/line_chart.dart`
  - `lib/src/chart/line_chart/line_chart_data.dart`
  - `lib/src/chart/line_chart/line_chart_helper.dart`
  - `lib/src/chart/line_chart/line_chart_painter.dart`
  - `lib/src/chart/pie_chart/pie_chart.dart`
  - `lib/src/chart/pie_chart/pie_chart_data.dart`
  - `lib/src/chart/pie_chart/pie_chart_helper.dart`
  - `lib/src/chart/pie_chart/pie_chart_painter.dart`
  - `example/lib/presentation/samples/line/line_chart_sample2.dart`
  - `example/lib/presentation/samples/pie/pie_chart_sample2.dart`
  - `test/chart/line_chart/line_chart_helper_test.dart`
  - `test/chart/pie_chart/pie_chart_helper_test.dart`
