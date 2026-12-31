# 01 · S01 — Settings landing, navigation and preference access

Status: ready-for-agent

## Parent

[Settings module spec](../spec.md)

## Objective

Give users one place to find settings and preserve access to existing tools.

## What to build

A grouped Settings landing with an avatar/profile row, General, Appearance, Transactions, Set once, Data & Backup and About & Updates destinations as their pages become available. Ship the landing with working existing destinations.

## Functional requirements

Keep current Tools, direct `/data` recovery, onboarding and app-lock behavior. Publish the shared contracts listed above and use the existing Session/Drift preference path. Legacy preferences must carry forward.

## UI/UX requirements

Use wireframe grouping and existing page chrome. Use a neutral profile fallback until S02 supplies the local profile. Hide upcoming destinations until functional.

## Acceptance criteria

Existing Settings entry opens the landing. Working rows navigate and Back returns to the expected screen. A preference change through the existing Settings surface reloads correctly after restart, and a failed write reports an error without showing an unsaved value. Direct recovery still opens from first run and ledger-open failure.

## Dependencies / Blocked by

None.

## Out of scope

Individual settings features, preference schema replacement, global redesign.

## Parallel execution readiness

Land first and hand off the route, page, preference and presentation contracts. The integrator owns the route/index thereafter.

## References

- Apply the [shared verification baseline](../spec.md#shared-verification).

## Comments
