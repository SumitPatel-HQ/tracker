# 03 · S03 — General & Category Management

Status: ready-for-agent

## Parent

[Settings module spec](../spec.md)

## Objective

Put the existing ledger defaults and category controls where the wireframe locates General.

## What to build

A General page with read-only English, Edit categories, Budget cycle start, and a Privacy group. Provide the read-only INR currency row under Set once on the landing via the Settings registration contract.

## Functional requirements

Reuse flat expense/income category create, edit, reorder and archive. Use the existing cycle confirmation and atomic budget move. Retain hide amounts on launch, authenticated lock changes, timeout and screenshot/recents protection through existing paths.

## UI/UX requirements

Use labelled rows and status values for fixed English and Indian rupee. Keep the lock timeout conditional and cycle move confirmation explicit.

## Acceptance criteria

Category order, cycle day and privacy selections survive restart. An archived referenced category remains visible on historical data. Cancelled cycle confirmation or auth does not apply changes. Existing INR values and month-end behavior reconcile.

## Dependencies / Blocked by

[01 / S01 — Settings landing](01-settings-landing-and-preferences.md).

## Out of scope

Translation, currency conversion, category hierarchy, new lock policy and reset.

## Parallel execution readiness

Own the General page and tests. The integrator wires the INR row and coordinates shared Tools entry points with S02.

## References

- Apply the [shared verification baseline](../spec.md#shared-verification).

## Comments
