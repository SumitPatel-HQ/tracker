# 04 · S04 — Appearance

Status: ready-for-agent

## Parent

[Settings module spec](../spec.md)

## Objective

Let users change theme and density through a dedicated page.

## What to build

Move the existing theme and Compact layout controls into Appearance and verify their app-wide effects.

## Functional requirements

Keep the existing System, Light and Dark modes and current persisted keys. System follows Android, and the density control retains its current app-wide effect. Apply changes live and handle a save failure consistently.

## UI/UX requirements

Show selected mode and toggle state using existing components. Use the current Sage palette and map preview choices to real theme states.

## Acceptance criteria

Explicit Light/Dark, System following the device, and compact density work and survive restart. Verify both palettes and compact accessibility. OD-02 and TKT-004 govern release palette sign-off.

## Dependencies / Blocked by

[01 / S01 — Settings landing](01-settings-landing-and-preferences.md). Product approval remains necessary for the release palette.

## Out of scope

Additional palettes, fonts, adaptive colors and density variants.

## Parallel execution readiness

Own Appearance and tests. Coordinate shared theme changes if the live bindings require edits.

## References

- Apply the [shared verification baseline](../spec.md#shared-verification).

## Comments
