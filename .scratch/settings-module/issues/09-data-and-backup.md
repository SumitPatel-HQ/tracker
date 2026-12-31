# 09 · S12 — Data & Backup

Status: ready-for-agent

## Parent

[Settings module spec](../spec.md)

## Objective

Make encrypted backup, restore and recovery understandable and safe on Android.

## What to build

Reorganize the existing Data page into Back up, Restore and a separate Reset ledger danger area. Extend the existing replace flow with an independently usable pre-restore MSB backup when a live ledger is present.

## Functional requirements

Reuse the existing versioned encrypted MSB snapshot and export/save/share UI plumbing. Cover accounts, events, postings, split allocations and memos, categories, budget cycles/caps and portable app preferences. File selection must enforce the current 64 MiB import ceiling against actual bytes even for unknown-length streams. Validate and stage before showing a privacy-aware replacement preview. Require explicit confirmation before replacing, and require a verified encrypted pre-restore backup saved to a separate user-selected document before any destructive swap. Use the current export passphrase rules and do not retain passphrases or device keys in preferences. Serialize writes across checkpoint and replacement or detect changed live state and restage before replacement. Abort safely if saving or verification fails, including a cancelled picker. Skip the pre-restore export on confirmed empty-ledger first run; if unreadable live data exists, preserve its encrypted recovery material and use a verified recovery path before permitting replacement. Keep Vault’s durable staging, swap, verification and rollback handling; retain the user’s pre-restore file after success. Keep the existing reset confirmation and lock flow.

## UI/UX requirements

Separate Save/Share, Choose backup/Preview, and Reset. Show current status and last successful backup, generic actionable failures and the replacement consequences. Honor hide-amounts in preview. Keep direct Data access from onboarding and recovery. No financial payloads, passphrases, paths or key material in release logs.

## Acceptance criteria

Round-trip a synthetic ledger with transfer, archived references, budget and split receipt allocations through a fresh install, including preferences, with exact balances. Restore over a live ledger produces a recoverable previous-ledger file. Wrong passphrase, tampered data, malformed relations, invalid split sums, oversize streams, picker cancellation, output failure and interrupted swap leave the previous ledger intact or recoverable without mixing rows. Verify repeat restore and failure recovery on a physical Galaxy A16 as part of existing gates.

## Dependencies / Blocked by

[01 / S01 — Settings landing](01-settings-landing-and-preferences.md) and existing Vault/restore implementation. Real-data release depends on the existing physical gates, including TKT-017.

## Out of scope

Plain JSON exports, merge restore, receipt images/PDFs, ZIP, automatic backup, folder retention, CSV/PDF interchange, WebDAV and Android cloud backup.

## Parallel execution readiness

Own Data UI, Vault/backup changes and focused recovery tests. Preserve portable preference compatibility. Coordinate preview formatting through the handoff. Existing file picker/share dependencies suffice for the proposed scope.

## References

- Apply the [shared verification baseline](../spec.md#shared-verification).
- See the [openGym source findings](../spec.md#opengym-source-findings-for-s12).

## Comments
