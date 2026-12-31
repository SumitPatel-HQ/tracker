# 02: Budget tracking chart suite — pace and cycle overlay graphs

**What to build:** Bring Budget up to parity with the researched tracking charts — this ticket implements **every** Budget chart that is currently absent, not just one: (1) a budget pace graph for the current cycle plotting cumulative spend by day against a horizontal limit line at the budget amount and a linear pace-to-limit line (where spend should be if perfectly on pace), with a today marker, so "am I ahead or behind pace?" is visible at a glance; and (2) a cycle overlay graph drawing the current cycle's cumulative spend curve emphasized over faded curves from past cycles, including a selected-category/cap series when a category is chosen, so pace can be compared cycle-to-cycle and category-by-category. Tapping a point on either graph opens History filtered to that day or range. This ticket is independent of ticket 01, runs in parallel with it, and keeps its charts in their own widgets so the two land in either order.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Pace graph plots cumulative spend by day within the current budget cycle for the total budget, with a horizontal limit line at the total limit and a linear pace-to-limit line from zero to the limit at cycle end, plus a marker at today
- [ ] When no limit is set (limit zero), the pace graph shows only the spend curve — no limit or pace lines and no fabricated values
- [ ] Selecting a category/cap shows the same pace graph for that category's spending against its cap limit, and clearing the selection returns to the total-budget pace graph
- [ ] Cycle overlay graph draws the current cycle's cumulative curve emphasized over previous cycles' curves at reduced opacity, for both the total budget and a selected category
- [ ] Tapping a point on the pace or overlay graph opens History filtered to that day (or cycle range for past-cycle curves), respecting account scope where applicable
- [ ] All series (daily cumulative spend per cycle, limit and pace-line endpoints, selected-category series) come from pure-Dart domain projections in integer minor units; widgets and painters only map projections to visuals, with no summing, cumulation, or cycle math in widget build
- [ ] Hidden-amounts mode shows no monetary values on either graph or its summary; cycles with no spending render a calm flat curve, never fake data
- [ ] Screen-reader summaries describe pace position (e.g. ahead/behind the pace line) for both graphs, and both remain usable at 320dp width with 2.0× font scale
- [ ] Domain projection tests and widget tests cover pace-line endpoints, no-limit behaviour, selected-category series, past-cycle overlay ordering/opacity inputs, account scoping, hidden amounts, and tap drill-down; `flutter analyze` is clean
