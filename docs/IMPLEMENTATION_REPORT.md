# Mindful Spend · V1.0 implementation report

31 December 2026 · Android preview · Synthetic data only

## Readiness

The 19 V1 feature areas have implementations. Physical acceptance is still open. The supplied release-variant APK is for private testing and uses the Android debug signing key. Do not enter personal financial information until the Galaxy A16 gates and product decisions in [PROGRESS.md](PROGRESS.md) are complete.

## Packaged build

The final APK was rebuilt after the Phase 5 fixes. Flutter analysis was clean. Android build-tools verified the v2 signature, minimum API 24, target API 36, absence of Internet permission, disabled automatic backup, both XML references, bundled fonts and encrypted SQLite libraries for arm64-v8a, armeabi-v7a and x86_64. Flutter emitted a CupertinoIcons font warning. The Android UI uses Material icons and has no direct CupertinoIcons references.

The earlier integrated build launched to onboarding on the API 37 emulator. The T3 screenshot request failed twice. The post-review build has host and package checks only. A physical-device retest is still required.
APK SHA-256 09D497875F27FB2D36394BA192A1623C7B8AE5DE87268759D55E298221206024

## Architecture

```text
Flutter screens + go_router + fl_chart
                 |
        Riverpod Session
           /          \
 pure Dart projections   Vault + secure storage + local_auth
            \          /
      Drift transaction and snapshot
                 |
     SQLite3 Multiple Ciphers
                 |
  encrypted staging and rollback files
```

One purchase creates one payment posting and one or more positive category allocations. Account totals use postings. Spending uses allocations. An internal transfer has two opposite postings and no allocations. The app stores integer paise, checks allocation sums before commit and rejects gross posting totals beyond the signed 64-bit range. This conservative limit includes voided entries to keep Undo safe. Budgets move to the newly selected anchor in the same calendar month when the cycle day changes.

## Implementation checklist

| V1 features | User-facing implementation | Evidence and limits |
|---|---|---|
| F-001, F-004, F-005 | Local onboarding, cash and bank accounts, opening balances, adjustments, defaults, archive, flat categories and ordering | Host onboarding and database tests. INR only |
| F-002, F-003 | Encrypted single-ledger Drift database, ten tables, five indexes, foreign keys, schema version 1 | Host file and Android emulator encryption proof |
| F-006, F-012 | Floating tab capsule, separate amber Add, dashboard, hide amounts, cycle spend, owned balance, recent activity | Both palettes and compact navigation tested |
| F-007, F-008 | Expense and income entry, system numeric keyboard, category selections, receipt splits, line memos, remainders, even distribution and editing | Five split widget tests plus ledger tests |
| F-010, F-011 | Transfers, search and filters, receipt detail, matched amounts, edits, atomic void and Undo | Transaction and workflow tests |
| F-013, F-014 | Clamped date cycles, monthly limits, independent category caps, exact 80% warning and 100% limit | Domain, persistence and display checks |
| F-016, F-017 | Spending trend, category ring, accessible lists, account and period controls, grouped drill-down | Projection tests and workflow navigation. Physical TalkBack unverified |
| F-018, F-019 | Device authentication curtain, timeout, screenshot protection, encrypted backup, preview and staged replacement | Host rollback, tamper and wrong-password tests. Emulator recovery passed. Physical authentication and interruption checks pending |
| F-020, F-029 | Local tools, preferences, system/light/dark, compact spacing, reset confirmations, licenses | Candidate dark palette pending sign-off |

## Team and verification

Astra implemented the visual system, screens, projection adapters, session, integration and follow-up fixes. Helium through Antigravity delivered Android setup, financial domain, Drift and encrypted storage. OpenCode completed two assignments targeted at Muse Ember 1.1 Free for formatters and split widget tests. Those task results did not independently identify the executed model. Sol through Codex performed independent reviews. The provider tools did not expose a weekly allowance balance. No paid fallback was requested.

| Check | Result |
|---|---|
| Flutter analysis | Clean |
| Host suite | 63 passed, including domain, DB, encrypted file, recovery, formatting and widget workflows |
| Android integration | 1 passed on x86_64 Medium Phone emulator using actual secure storage, encrypted header, keyless rejection, keyed reopen and restore under a fresh key |
| Physical Galaxy A16 | Unavailable. No result for biometric/PIN fallback, recents, TalkBack, performance, process-kill recovery or ARM device installation |
| CI | Workflow added. Hosted execution unverified |

## Sol reviews

### Phase 3 · Financial foundation

**Result at review — fixes required.** Sol ran 30 tests successfully. A separate probe demonstrated a critical mutable allocation race and possible integer wraparound. Moderate findings covered retry overwrites, duplicate openings, off-anchor budgets and inconsistent snapshots. Minor findings covered projection tests and lint. Astra froze lines, validated inside transactions with exact arithmetic, separated edits from inserts, guarded openings, migrated cycle boundaries and made reads transactional. Added replay, concurrency, overflow and projection coverage. Follow-up host tests passed.

### Phase 4 · Integration

**Result at review — fixes required.** Sol reported 34 checks passed and no critical finding. Moderate findings were overflow in aggregation, reveal of hidden amounts on edit and future dates appearing in only some Insights totals. A grouped category filter also showed one category. Astra added transactional range checks, overflow-safe slice comparisons, explicit reveal before editing, a common elapsed Insights period and a grouped filter option. The 63-test host run includes range rejection, chart projections and compact split editing. Individual privacy and drill-down paths still need device checks.

### Phase 5 · Final independent review

**Result at review — synthetic preview only.** Sol independently confirmed the APK signature, permissions, extraction exclusions and bundled native libraries. The review identified one critical recovery gap between the last file rename and the next marker write, a moderate lockout risk when restoring onto a phone without credentials, and a minor weakness in the rollback fixture.

Astra added recovery of the pending key when the rename has completed but the marker still says swapping. A failed key check preserves the recovery material. The swap now rejects a busy checkpoint or remaining WAL data. App lock offers an explicit warning only when the platform reports no credentials and rechecks before disabling the lock. Cancellation does not authorize access. Tests now distinguish the live and replacement ledgers and exercise both interruption points. All 13 focused host checks passed after the changes, including the two added cases. The prior 63 host results and 13 focused follow-ups overlap. No second Sol review was requested.

## Limitations and deferred scope

- App lock is optional. Screenshot protection stays on. Keep an independent encrypted backup and its passphrase. Recovery loads the archive in memory and the picker checks a 64 MiB limit when file length is available.
- Drift can emit a debug-only multiple-database warning during staged restore. The staging connection uses a separate file. The current repository loads a complete posted ledger snapshot after writes. Large-ledger profiling and UI checks with the keyboard, TalkBack and long labels remain open.
- No linked refunds, credit cards, CSV tools, schedules, reminders, proportional splits, tags, rollover, OCR, UPI/SMS ingestion, cloud sync or household sharing. No competitor assets were imported.
- See [the revised scope](planning/MVP.md), [dependency notices](../NOTICE.md) and [progress and sign-offs](PROGRESS.md).
