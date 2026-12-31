# ARCHITECTURE.md — Mindful Spend System Architecture (Simplified V1.0)

- **Date:** 2026-12-31
- **Pattern:** Layered Clean-Boundary Architecture (single Flutter + Dart runtime, local-only)

> [!NOTE]
> **Simplification (2026-12-31):** Removed `Notifier` (local reminders), `Schedule`/`Occurrence`, `LinkedRefund`, and `CsvExporter` (pending `OD-12`) ports from V1.0. No interfaces or infrastructure are created exclusively for deferred V1.5/V2.0+ features.

---

## 1. Layer Ownership & Dependency Direction

Dependencies flow **strictly downward** toward pure Dart domain rules and repository interfaces. **No Flutter, Drift, or platform-plugin imports are permitted inside `domain/`.**

```mermaid
flowchart TD
    Views["Views & Chart Adapters<br/>(lib/features/*/presentation/, fl_chart wrappers)"]
    Controllers["Riverpod Controllers / Notifiers<br/>(Drafts, Theme, Lock Gate)"]
    UseCases["Application Use Cases<br/>(RecordReceipt, EditSplit, Transfer, Void/Undo, Backup/Restore)"]
    Domain["Pure Dart Ledger Rules<br/>(lib/domain/ — RULE-001..005, 007..009, 011..012)"]
    Ports["Repository & Service Interfaces<br/>(LedgerRepo, SecureKeyStore, AuthGate, BackupCrypto)"]
    DriftAdapter["Drift + sqlite3mc Adapter<br/>(lib/data/db/ — 10 Tables, Atomic Tx, FKs)"]
    PlatformAdapter["Platform Service Adapters<br/>(lib/platform/ — KeyStore, local_auth, SAF, Crypto)"]

    Views --> Controllers
    Controllers --> UseCases
    UseCases --> Domain
    UseCases --> Ports
    DriftAdapter -.->|implements| Ports
    PlatformAdapter -.->|implements| Ports
```

### Simplified V1.0 Directory Layout
```text
lib/
  app/                # Router (go_router), shell capsule, lock curtain, bootstrap
  theme/              # DESIGN_SYSTEM.md light & dark tokens, typography, M3 ThemeData
  domain/             # Pure Dart ONLY: money, cycle, split, transfer, budget, chart models
  application/        # Use cases: RecordReceipt, EditSplit, RecordTransfer, VoidEvent, Backup/Restore
  data/
    db/               # Drift v1 tables (10 tables), DAOs, migrations, sqlite3mc setup hook
    repositories/     # Concrete implementations of LedgerRepo & shared query projections
    backup/           # Portable encrypted backup format, staging & rollback manager
  platform/           # flutter_secure_storage, local_auth, file_picker, share_plus, cryptography
  features/
    onboarding/       # SCR-001
    dashboard/        # SCR-002
    quick_add/        # SCR-003, SCR-004 (Split Editor)
    budget/           # SCR-005
    insights/         # SCR-006 + fl_chart adapters (LineChart, PieChart)
    history/          # SCR-007
    settings/         # SCR-009, SCR-010 (Local Tools), SCR-011 (Backup/Restore)
test/
  domain/             # Fast pure-Dart tests (T01-T04, T06, E01-E02, E06-E09, E11-E13)
  data/               # In-memory Drift DB, migration & idempotency tests
  widgets/            # 320dp, 2.0x textScale, light/dark, chart adapter tests (CH-01..CH-07, T10)
  goldens/            # Visual regression fixtures (light & dark)
integration_test/     # Physical Galaxy A16 tests (encryption header, T09 restore)
```

---

## 2. Write Sequence (Atomic Purchase / Split Receipt / Transfer)

Every write passes through one validated, ACID-atomic transaction. No UI state ever updates a cached account balance directly.

```mermaid
sequenceDiagram
    actor User
    participant UI as "Quick Add / Split Editor"
    participant Ctrl as "Draft Controller"
    participant UC as "RecordReceipt Use Case"
    participant Dom as "Pure Dart Validator"
    participant DB as "Drift Transaction (sqlite3mc)"

    User->>UI: Enter total + allocations, tap Save
    UI->>Ctrl: Submit (in-flight lock ON)
    Ctrl->>UC: Command + idempotency_key
    UC->>Dom: Validate minor units, sum(alloc) == abs(total)
    alt Invalid (e.g. ±1 paisa mismatch)
        Dom-->>UI: Typed error (zero DB writes)
    else Valid
        UC->>DB: BEGIN IMMEDIATE
        DB->>DB: Insert/Update Event (UNIQUE idempotency_key)
        DB->>DB: Insert/Update Posting row(s)
        DB->>DB: Insert/Update Allocation row(s)
        DB->>DB: Re-verify event-kind invariants inside tx before COMMIT
        DB->>DB: COMMIT
        DB-->>UI: Stream invalidation (Home, Budget, Insights, History)
        UI-->>User: Pop sheet once + confirmation snackbar
    end
```

---

## 3. Read / Projection Sequence (Single Source of Truth)

Dashboard (`SCR-002`), Budget (`SCR-005`), Insights (`SCR-006`), and History (`SCR-007`) consume **shared Drift reactive projection queries** parameterized by `(ledger_id, period_start, period_end, account_scope)`:

- **Account Balances (`RULE-004`):** `SUM(posting.amount_minor)` joined with `events` where `events.status = 'posted'`, grouped by `account_id`.
- **Category Spending (`RULE-009`):** `SUM(alloc.amount_minor)` where `event.kind = 'purchase'`, `event.effective_local_date IN [start, end)`, and `event.status = 'posted'`.
- **Immutable View Models:** `fl_chart` adapters receive pre-computed, sorted `DailySpendSeries` and `CategoryRingProjection` structs — zero SQL or integer-to-paise math inside widget `build()`.

---

## 4. Backup, Staged Restore & Rollback Architecture (`T09`)

```mermaid
flowchart LR
    File["User Backup File<br/>(Argon2id + XChaCha20-Poly1305)"] --> Decrypt["Decrypt & Verify AEAD Tag"]
    Decrypt -->|Fail| Abort1["Abort & Delete Temp<br/>(Live DB Untouched)"]
    Decrypt -->|Pass| Stage["Re-encrypt w/ Device DEK into .staging.sqlite<br/>(Marker: validating)"]
    Stage --> Validate["Validate Schema, PRAGMA integrity_check,<br/>FKs, Row Counts & Balances"]
    Validate -->|Fail| Abort2["Delete .staging.sqlite & Marker<br/>(Live DB Untouched)"]
    Validate -->|Pass| Preview["Show Counts, Date Range<br/>& Total Owned Balance"]
    Preview -->|User Confirms| Close["Close DB Connections + WAL Checkpoint<br/>(Marker: swapping)"]
    Close --> Swap["Rename live → .rollback.sqlite<br/>Rename .staging → live<br/>(Marker: verifying)"]
    Swap -->|Open & Verify OK| Mark["Marker: committed<br/>(Keep .rollback until next clean boot)"]
    Mark -->|Next Clean App Open| Clean["Delete .rollback.sqlite & Marker"]
    Swap -->|Crash / Error| Rollback["Next Boot Restores .rollback.sqlite"]
```

- **No plaintext staging on disk:** Decrypted backup bytes stream directly into an **encrypted** `.staging.sqlite` using the active device KeyStore DEK.
- **Pre-swap flush:** Run `PRAGMA wal_checkpoint(TRUNCATE)` **before** closing the final Drift/SQLite connection so no stale `-wal`/`-shm` sidecars survive.
- **Durable recovery marker (`restore_state.json`):** Written atomically with `fsync` (`validating` → `swapping` → `verifying` → `committed`). If killed while `swapping`, boot recovery handles all **4 possible on-disk states** deterministically:
  1. `live` exists, `.staging` exists, `.rollback` absent → keep `live`, delete `.staging`.
  2. `live` absent, `.staging` exists, `.rollback` exists → rename `.rollback` → `live`, delete `.staging` (abort partial swap).
  3. `live` exists, `.staging` absent, `.rollback` exists → verify `live`; if valid advance to `verifying`/`committed`, else rename `.rollback` → `live`.
  4. `live` absent, `.staging` absent, `.rollback` exists → rename `.rollback` → `live`.
- Retain `.rollback.sqlite` until the next clean app open verifies the restored DB.
- **Key Separation:** Live DB uses a random Android KeyStore **DEK**. Portable backups use an independent user **passphrase** derived via `Argon2id`.
- **No-Network Guarantee:** Zero HTTP/sync/analytics libraries in `lib/`; zero `android.permission.INTERNET` in `src/main/AndroidManifest.xml`.

---

## 5. Error Recovery & Lifecycle Rules

- **Database open failure:** Hold UI on a calm recovery screen offering *Retry* or *Restore from backup* — never auto-wipe the existing `.sqlite` file.
- **App resume / backgrounding:** `WidgetsBindingObserver` records timestamp; if elapsed time `>= lockTimeout`, show opaque lock curtain (`SCR-012`) **before** rendering any financial values.
- **In-flight crash safety:** SQLite WAL journaling + atomic transactions roll back partial writes cleanly on restart.
- **Void & Undo:** Voiding sets `event.status = 'voided'` atomically (preserving linked rows for instant Undo within snackbar window).
