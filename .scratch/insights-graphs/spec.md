# Insights & Budget Graphs — Research Spec

**Status:** ready-for-agent
**Source:** Cashew (`jameskokoska/Cashew`) at commit `9cfbe50c16d95429891d44faf5f2c77a3abdb93b`, inspected 2026-12-31. Concepts only — no Cashew code, icons, or assets are copied (per `AGENTS.md`).

## What Cashew uses (all `fl_chart`, theirs 0.68.0 / ours 1.3.2)

| Cashew view | Chart type | Behaviour worth having |
|---|---|---|
| All Spending / wallet details | Daily line (`PastSpendingGraph` → multi-series line wrapper) | Cumulative-running-total mode, budget-limit reference line, "today" marker, tap point → filtered transactions |
| All Spending history (sticky header) | Per-period line (`BudgetHistoryLineGraph`) | One point per period over many periods, load-more-periods, **Cumulative** (single net line) vs **Per-period** (separate expense + income lines) |
| Budget detail | Budget line (`BudgetLineGraph`) | Current + past cycle curves overlaid (older = lower opacity), limit line at budget amount, recolors for selected category |
| Home / Budget / wallet | Pie/donut (`PieChartWrapper` / `PieChartDisplay`) | Touched slice expands and scales its badge, icon + % badges, slice ↔ category-row highlight, swipeable expense/income pages |
| Home (optional) | Calendar heatmap (`HomePageHeatMap`) | Day-cell grid by month, cell intensity = that day's spending |

A per-period `BarChart` wrapper also exists in their tree but no page at this commit wires it up; we add bars as a toggle view of the per-period series regardless, since it is a chart type absent here.

Deliberately excluded: Cashew's curved-line rendering. Our chart audit requires straight-segment fallback where curves could overshoot (spikes, refund crossings), so existing straight daily lines stay.

## Complete missing-chart inventory → ticket mapping

Mindful Spend `SCR-006` Insights ships exactly two charts (daily-spend line for This/Last cycle/Last 7d, category ring), and Budget ships progress bars only. Everything below is absent today; the two parallel tickets together implement **all** of it, partitioned by screen so neither blocks the other:

| # | Missing chart / behaviour | Ticket |
|---|---|---|
| 1 | Multi-cycle per-period trend line (one point per cycle, load older cycles) | 01 |
| 2 | Per-period bar view of the same cycle series (line/bars toggle) | 01 |
| 3 | Cumulative running-total mode + expense/income dual series on trend charts | 01 |
| 4 | Calendar heatmap of daily spending intensity (load older months) | 01 |
| 5 | Interactive pie: touched slice expands, % labels, slice ↔ list highlight sync, income ring | 01 |
| 6 | Budget pace graph: within-cycle cumulative spend vs limit line and linear pace-to-limit line, today marker | 02 |
| 7 | Budget/category cycle overlay: current cycle curve emphasized over faded past-cycle curves, selected-category series | 02 |

Items 1 and 7 are distinct views of history: 1 is one total per cycle across cycles; 7 overlays the whole within-cycle spend curve of several cycles for pace comparison.

## Rules for both tickets

- Each chart is a vertical slice: pure-Dart integer-paise projection → chart widget → tap-to-History drill-down → tests. No business math in widgets (`AGENTS.md`, `docs/FINANCIAL_LOGIC.md`).
- Respect the existing account scope and hidden-amounts mode everywhere.
- Each ticket keeps its charts in their own widgets so the two can land in either order.
- Overlaps planned V1.5 work: `F-028` (period comparisons) with ticket 01, `F-030` (calendar view) with the heatmap in ticket 01.
