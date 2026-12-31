# 01: Insights chart suite — all missing graphs

**What to build:** Bring Insights up to parity with the researched chart set — this ticket implements **every** Insights chart that is currently absent, not just one: (1) a multi-cycle trend with one point per budget cycle over at least the six most recent cycles, older cycles loadable on demand; (2) a per-period bar view of the same cycle series, switchable with the line view; (3) Cumulative (running net total) vs Per-period (separate expense and income series) modes on the trend charts, including the existing daily trend; (4) a calendar heatmap of daily spending intensity grouped by month, older months loadable on demand; and (5) an interactive category ring — touched slice expands, percentage labels on rows, slice ↔ list highlight sync, and an income ring alongside the expense ring. Every chart taps through to History filtered to the tapped cycle, day, or category. This ticket is independent of ticket 02, runs in parallel with it, and keeps its charts in their own widgets so the two land in either order.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Multi-cycle trend line shows one point per budget cycle for at least the six most recent cycles, respects the account scope, and loads older cycles on demand without leaving Insights
- [ ] The same cycle series can be viewed as per-period bars (line/bars toggle), with bar heights reconciling exactly to the line totals in integer minor units
- [ ] Cumulative mode draws the running net total across cycles and Per-period mode draws expense and income as separate series (zero-income cycles handled gracefully); the existing daily trend gains the same cumulative mode and income series
- [ ] Calendar heatmap shows daily spending intensity by month with month labels and load-older-months; zero-spend days are calm empty cells, future days never appear as spending, and day totals are reachable without relying on colour alone
- [ ] Category ring: tapping/touching a slice expands it and highlights the matching list row (and vice versa), strategy rows show percentages, and an income ring is available next to the expense ring using the same interaction
- [ ] Every chart drills down: trend point/bar → History for that cycle, heatmap cell → History for that day, ring slice/row → History for that category, all respecting account scope
- [ ] All series (per-cycle totals, cumulative running totals, daily totals, income-by-category) come from pure-Dart domain projections in integer minor units; widgets and painters only map projections to visuals, with no summing, grouping, or cycle math in widget build
- [ ] Hidden-amounts mode shows no monetary values on any chart, label, or summary; empty data renders a calm state with never fake chart data
- [ ] Screen-reader summaries describe each chart, and all charts remain usable at 320dp width with 2.0× font scale
- [ ] Domain projection tests and widget tests cover per-cycle line/bars reconciliation, cumulative vs per-period series, income ring, heatmap zero/future days, load-more behaviour, account scoping, hidden amounts, and every drill-down; `flutter analyze` is clean
