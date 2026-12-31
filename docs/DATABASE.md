# DATABASE.md — Mindful Spend Drift / SQLite Schema (Simplified V1.0)

- **Engine:** SQLite via `sqlite3` v3.x build hooks (`source: sqlite3mc`), managed by **Drift** (`schemaVersion = 1`).
- **Monetary rule:** **100% integer minor units (`INTEGER`, 64-bit signed int = paise for INR). ZERO `REAL` or `FLOAT` columns for money.**
- **Referential integrity:** `PRAGMA foreign_keys = ON;` executed in `NativeDatabase.setup` before every connection.
- **Canonical formulas:** See [`docs/FINANCIAL_LOGIC.md`](FINANCIAL_LOGIC.md).

> [!NOTE]
> **Schema simplification (2026-12-31):** Tables and columns exclusively required by deferred V1.5 features have been **removed from `schemaVersion = 1`**:
> - Removed `tags` & `event_tags` (deferred to V1.5).
> - Removed `schedules` & `occurrences` + `idx_occ_due` (deferred to V1.5 `F-015`/`F-038`).
> - Removed `events.original_event_id`, `allocations.original_allocation_id`, `refund` event kind, and `idx_alloc_orig` (deferred to V1.5 `F-009`).
> - Removed `categories.parent_id` (deferred to V1.5 `F-022`).
> - Removed `budget_cycles.carry_minor` (deferred to V1.5 `F-023`).
>
> **Result:** V1.0 drops from **14 tables → 10 minimal tables** (`8` domain + `2` meta/prefs), with zero unused columns.

---

## 1. Revised V1.0 Entity-Relationship Diagram

```mermaid
erDiagram
    LEDGER ||--o{ ACCOUNT : owns
    LEDGER ||--o{ CATEGORY : owns
    LEDGER ||--o{ EVENT : contains
    LEDGER ||--o{ BUDGET_CYCLE : defines

    ACCOUNT ||--o{ POSTING : records
    EVENT ||--|{ POSTING : posts
    EVENT ||--o{ ALLOCATION : allocates
    CATEGORY ||--o{ ALLOCATION : classifies

    BUDGET_CYCLE ||--o{ CATEGORY_CAP : limits
    CATEGORY ||--o{ CATEGORY_CAP : caps
```

---

## 2. V1.0 Table Definitions (`schemaVersion = 1`)

### `ledgers`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `TEXT` | `PK` (UUID v4) | Single active ledger in V1.0 |
| `name` | `TEXT` | `NOT NULL` | Display name |
| `currency_code` | `TEXT` | `NOT NULL` (e.g., `'INR'`) | Immutable after first event |
| `minor_unit_scale` | `INTEGER` | `NOT NULL DEFAULT 2` | `2` for INR (`100` paise = `₹1`) |
| `cycle_anchor_day` | `INTEGER` | `NOT NULL CHECK(1..31)` | Original anchor (recomputed each month) |
| `created_at_utc` | `INTEGER` | `NOT NULL` | Unix epoch millis |

### `accounts`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `TEXT` | `PK` (UUID v4) | Stable ID |
| `ledger_id` | `TEXT` | `NOT NULL FK -> ledgers.id` | |
| `name` | `TEXT` | `NOT NULL` | e.g., `HDFC Bank`, `Cash` |
| `kind` | `TEXT` | `NOT NULL CHECK(kind IN ('bank','cash'))` | `credit_card` pending `OD-11` |
| `is_default` | `INTEGER` | `NOT NULL DEFAULT 0` | Quick Add pre-selection |
| `is_archived` | `INTEGER` | `NOT NULL DEFAULT 0` | Never hard-delete with postings |
| `sort_order` | `INTEGER` | `NOT NULL DEFAULT 0` | Stable ordering |
| `created_at_utc` | `INTEGER` | `NOT NULL` | |

### `categories`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `TEXT` | `PK` (UUID v4) | |
| `ledger_id` | `TEXT` | `NOT NULL FK -> ledgers.id` | |
| `name` | `TEXT` | `NOT NULL` | Unique active name per ledger |
| `kind` | `TEXT` | `NOT NULL CHECK(kind IN ('expense','income'))` | Mode filter |
| `icon_key` | `TEXT` | `NOT NULL` | Local Material/vector icon key |
| `color_hex` | `TEXT` | `NOT NULL` | Palette-validated token |
| `is_system` | `INTEGER` | `NOT NULL DEFAULT 0` | `1` for built-in `Uncategorized` |
| `is_archived` | `INTEGER` | `NOT NULL DEFAULT 0` | Archive instead of delete |
| `sort_order` | `INTEGER` | `NOT NULL DEFAULT 0` | |

### `events`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `TEXT` | `PK` (UUID v4) | |
| `ledger_id` | `TEXT` | `NOT NULL FK -> ledgers.id` | |
| `kind` | `TEXT` | `NOT NULL CHECK(kind IN ('opening','purchase','income','transfer','correction'))` | Explicit enum (`refund` added in V1.5 `v2`) |
| `status` | `TEXT` | `NOT NULL DEFAULT 'posted' CHECK(status IN ('posted','voided'))` | Atomic void + Undo |
| `effective_local_date` | `TEXT` | `NOT NULL` (`YYYY-MM-DD`) | DST-safe local calendar date |
| `created_at_utc` | `INTEGER` | `NOT NULL` | Audit timestamp |
| `updated_at_utc` | `INTEGER` | `NOT NULL` | |
| `merchant` | `TEXT` | `NULL` | Optional merchant/title |
| `note` | `TEXT` | `NULL` | Optional note |
| `idempotency_key` | `TEXT` | `NOT NULL UNIQUE` | Blocks duplicate taps/retries |
| `payment_method` | `TEXT` | `NULL` | Optional free metadata (`UPI`, `Card`, `Cash`) |
| `voided_at_utc` | `INTEGER` | `NULL` | Populated when `status='voided'` |

### `postings`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `TEXT` | `PK` (UUID v4) | |
| `event_id` | `TEXT` | `NOT NULL FK -> events.id` | |
| `account_id` | `TEXT` | `NOT NULL FK -> accounts.id` | |
| `amount_minor` | `INTEGER` | `NOT NULL CHECK(amount_minor != 0)` | Signed (`-` outflow, `+` inflow) |

### `allocations`
| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `TEXT` | `PK` (UUID v4) | |
| `event_id` | `TEXT` | `NOT NULL FK -> events.id` | Present even for 1-category purchases |
| `category_id` | `TEXT` | `NOT NULL FK -> categories.id` | |
| `amount_minor` | `INTEGER` | `NOT NULL CHECK(amount_minor > 0)` | **Always positive** |
| `sort_order` | `INTEGER` | `NOT NULL DEFAULT 0` | Stable tie-breaking order (`T03`) |
| `line_note` | `TEXT` | `NULL` | Optional per-line memo |

### `budget_cycles` & `category_caps`
- `budget_cycles`: `id (PK)`, `ledger_id (FK)`, `start_date (TEXT YYYY-MM-DD)`, `end_date (TEXT YYYY-MM-DD, exclusive)`, `total_limit_minor (INTEGER >= 0)`. `UNIQUE(ledger_id, start_date)`.
- `category_caps`: `id (PK)`, `budget_cycle_id (FK)`, `category_id (FK)`, `cap_minor (INTEGER >= 0)`. `UNIQUE(budget_cycle_id, category_id)`.

### `app_preferences` & `schema_meta`
- `app_preferences`: non-sensitive key/value (`theme_mode`, `lock_timeout_sec`, `flag_secure`, `hide_amounts`). **Zero secrets/DEKs stored here.**
- `schema_meta`: `schema_version`, `export_format_version`, `last_backup_at_utc`.

---

## 3. V1.0 Indexes (5 Indexes)

| Index | Columns | Purpose |
|---|---|---|
| `idx_events_ledger_date` | `events(ledger_id, status, effective_local_date DESC)` | History grouping, cycle totals, chart range |
| `idx_postings_account` | `postings(account_id, event_id)` | Fast account balance aggregation |
| `idx_postings_event` | `postings(event_id)` | Event join & transfer checks |
| `idx_alloc_event` | `allocations(event_id, sort_order)` | Expandable split lines |
| `idx_alloc_category` | `allocations(category_id, event_id)` | Category reports & filtered History |

---

## 4. Atomic Transaction Rules & Constraints (V1.0)

Inside every Drift `transaction(() async { ... })`:
1. **`purchase`:** `1` Posting (`< 0`), `>= 1` Allocation (`> 0`), `sum(alloc) == abs(posting)`.
2. **`income`:** `1` Posting (`> 0`), `>= 1` Allocation (`> 0`) with `income` category, `sum(alloc) == abs(posting)`.
3. **`transfer`:** `2` Postings (`account_a != account_b`, `p1 + p2 == 0`), `0` Allocations.
4. **`opening` / `correction`:** `1` Posting (`!= 0`), `0` Allocations.
5. **Void & Undo:** Atomically toggle `events.status` between `'posted'` and `'voided'` (`voided_at_utc` set/cleared). Never delete a single transfer leg.

---

## 5. Planned V1.5 Migration Preview (`schemaVersion = 2`)

Do **not** create these columns/tables in V1.0; add via tested Drift `MigrationStrategy` when V1.5 starts:
- `F-009` (Linked Refunds): add `events.original_event_id`, `allocations.original_allocation_id`, `idx_alloc_orig`, and `'refund'` event kind.
- `F-015` / `F-038` (Bills & Subscriptions): add `schedules`, `occurrences`, and `idx_occ_due`.
- `F-022` (Subcategories): add nullable `categories.parent_id`.
- `F-023` (Rollover): add `budget_cycles.carry_minor DEFAULT 0`.
- Tags: add `tags` and `event_tags`.

---

## 6. Migrations, Archive & Restore Policy

- **Migrations:** Explicit step-by-step Drift `MigrationStrategy` (`from` → `to`) tested against frozen fixture DBs from prior versions. Always snapshot live DB before destructive migration.
- **Archive policy:** Never hard-delete accounts or categories referenced by `postings`/`allocations`. Set `is_archived = 1`.
- **Restore policy:** Decrypt directly into an **encrypted** `.staging.sqlite` (device DEK; never plaintext on disk), validate (`PRAGMA integrity_check`, `PRAGMA foreign_key_check`, schema version, row counts, balances), and show preview. Run `PRAGMA wal_checkpoint(TRUNCATE)` **before** closing the final DB connection, then execute the two-rename swap under durable `restore_state.json` (`validating` → `swapping` → `verifying` → `committed`). On boot under `swapping`, recover deterministically for all 4 rename states (see [`ARCHITECTURE.md`](ARCHITECTURE.md) §4). Retain `.rollback.sqlite` until next clean app open (`T09`).
