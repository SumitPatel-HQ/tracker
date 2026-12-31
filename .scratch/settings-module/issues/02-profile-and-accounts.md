# 02 · S02 — Profile & Accounts

Status: ready-for-agent

## Parent

[Settings module spec](../spec.md)

## Objective

Personalize the local profile and manage ledger accounts in one place.

## What to build

A page with editable name and bundled profile icon above existing account management.

## Functional requirements

Save the trimmed display name and icon ID together as portable preferences. Clearing the name restores the default label. Use a 40-character limit and reject or default unknown icon IDs safely. Profile changes update the Settings card. Reuse existing cash/bank account create/edit, default and archive workflows and preserve references and opening-balance rules.

## UI/UX requirements

Rounded profile card, labelled icon picker, separate Accounts group and existing form/save patterns. Show a sensible account empty state.

## Acceptance criteria

Name/icon survive restart and the landing reflects them. Cancel leaves preferences unchanged. Existing account edits, default selection and archive work from the new page and historical rows still resolve archived accounts.

## Dependencies / Blocked by

[01 / S01 — Settings landing](01-settings-landing-and-preferences.md).

## Out of scope

Photo imports, login, cloud identity, extra account types and new accounting flows.

## Parallel execution readiness

Own the profile page, preference keys and tests. Reuse existing account form entry points. The integrator coordinates legacy Tools changes with S03.

## References

- Apply the [shared verification baseline](../spec.md#shared-verification).

## Comments
