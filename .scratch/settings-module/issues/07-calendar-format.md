# 07 · S10 — Calendar Format

Status: ready-for-agent

## Parent

[Settings module spec](../spec.md)

## Objective

Make date presentation configurable while keeping ledger dates consistent.

## What to build

A Calendar Format page with date example, Date format, Date picker entry mode and First weekday.

## Functional requirements

Default to the current English short date (`2 Jan 2026`), offer ISO display (`2026-01-02`), calendar vs typed picker entry, and default/Monday/Sunday for app calendar grids. Apply date labels to existing History, Quick Add, reporting and backup previews. Use Flutter pickers and scoped calendar configuration that retains English; typed picker input follows its displayed hint. Date formatting does not affect the stored date, budget cycles, filters or exports.

## UI/UX requirements

Show an example using one known date per option. Verify both picker modes, accessible calendar headers and legible labels at narrow widths.

## Acceptance criteria

Settings reload after restart and affect date labels and picker behavior. Verify a month boundary and leap day and show that budgets and stored transaction dates are identical after changing preferences.

## Dependencies / Blocked by

[01 / S01 — Settings landing](01-settings-landing-and-preferences.md).

## Out of scope

Scheduled calendar, time zone changes, and clock format/date-time controls until the app has a user-facing time-of-day consumer.

## Parallel execution readiness

Own page, date policy and isolated tests. Reserve existing consumer files after S06/S07/S12 and coordinate active chart edits.

## References

- Apply the [shared verification baseline](../spec.md#shared-verification).

## Comments
