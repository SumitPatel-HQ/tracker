# 08 · S11 — Number Format

Status: ready-for-agent

## Parent

[Settings module spec](../spec.md)

## Objective

Let users choose how numbers are displayed without changing accounting.

## What to build

A page with INR grouping and percentage precision choices and previews. Preserve Indian grouping and the current percentage precision as defaults.

## Functional requirements

Offer Indian and international grouping for displayed INR amounts. Keep fixed two-decimal money display and existing input parsing. Offer 0, 1 or 2 places for percentage presentation wherever percentages are already displayed. Use exact input values and preserve existing thresholds, signs and hidden-amounts handling. Apply the setting to existing visible amount and percent presentation, including charts and previews.

## UI/UX requirements

Show `₹1,23,456.78` and `₹123,456.78` examples plus a representative percentage. Align numeric labels using the existing typography.

## Acceptance criteria

Choices survive restart. Verify zero, negatives, large values and hidden amounts. Changing grouping/precision leaves balances, split validation and budget band decisions identical.

## Dependencies / Blocked by

[01 / S01 — Settings landing](01-settings-landing-and-preferences.md).

## Out of scope

Storage precision, alternate currencies, decimal input/parsing changes and OS keyboard layout.

## Parallel execution readiness

Own the page, number policy and isolated tests. Overlapping consumer files are handed off after S10.

## References

- Apply the [shared verification baseline](../spec.md#shared-verification).

## Comments
