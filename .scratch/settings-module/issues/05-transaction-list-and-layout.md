# 05 · S06 — Transaction List & Layout

Status: ready-for-agent

## Parent

[Settings module spec](../spec.md)

## Objective

Let users control how transactions appear and which row actions are visible in History.

## What to build

A layout page with synthetic previews of Standard and Detailed rows, an account-label switch, daily spend header visibility and optional visible row actions.

## Functional requirements

Apply persisted choices to History. Standard matches current behavior. Detailed shows the existing note when present and the split count if applicable. Default account and daily subtotal labels match current behavior. Visible actions expose the existing Edit/void flows while row tap still opens details. Daily totals use the current filtered spending projection, including matched allocations, and hidden amounts remain masked.

## UI/UX requirements

Provide compact real-component previews using synthetic rows. Keep actions reachable with labelled controls and preserve distinct matched/full receipt amounts.

## Acceptance criteria

Preferences survive restart and visibly affect History. A category-filtered split contributes only its matching allocation, transfers do not inflate spend, and edit/void/Undo behave correctly from both paths. Hiding a daily total or account label leaves the relevant information accessible in details.

## Dependencies / Blocked by

[01 / S01 — Settings landing](01-settings-landing-and-preferences.md).

## Out of scope

Tags, pinning, gesture-only shortcuts, new accounting and changes to Home’s recent transactions layout.

## Parallel execution readiness

Own History/layout code and focused tests until the formatting handoff. Keep the History-only options scoped when using the shared Activity row.

## References

- Apply the [shared verification baseline](../spec.md#shared-verification).

## Comments
