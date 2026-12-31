# 06 · S07 — Transaction Entry Preferences

Status: ready-for-agent

## Parent

[Settings module spec](../spec.md)

## Objective

Let users choose how new transaction entry opens.

## What to build

Preferences for default Expense/Income, Transfer shortcut visibility, and whether existing optional details start expanded. Reflect the wireframe’s entry preferences through supported features.

## Functional requirements

Use persisted defaults on ordinary new Quick Add entry only. Transfer remains reachable through an existing or dedicated explicit entry path when its shortcut is hidden. Explicit entry intents override defaults. Preserve mandatory editor inputs, split support, draft state, system keypad and validation. Existing stored transactions always initialize edits from their own data.

## UI/UX requirements

Name each behavior and include the current selection. Use the existing expandable More section and a discoverable Transfer action.

## Acceptance criteria

Each preference survives restart. Test new entry defaults and shortcut off/on, successful transfer through the alternate path, edit preservation and exact split validation.

## Dependencies / Blocked by

[01 / S01 — Settings landing](01-settings-landing-and-preferences.md).

## Out of scope

Receipt attachments, generated titles, arbitrary prompt sequences, scheduled transactions, and custom keypad.

## Parallel execution readiness

Own the entry page, Quick Add integration and tests. Finish shared entry call-site edits before the formatting handoff.

## References

- Apply the [shared verification baseline](../spec.md#shared-verification).

## Comments
