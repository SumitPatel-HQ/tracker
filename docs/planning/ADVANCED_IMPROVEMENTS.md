# ADVANCED_IMPROVEMENTS.md — Mindful Spend V1.5 Polish & Extensions

- **Date:** 2026-12-31 (Revised — includes deferred V1.0 items & recurring/subscriptions)
- **Stage:** **`V1.5 — Advanced Improvements`** — **13 Canonical Features** (`F-009`, `F-015`, `F-021`–`F-028`, `F-030`, `F-031`, `F-038`)
- **Estimated Total Solo-Dev Effort:** **`20.5–26.0 dev days`** *(1 dev day = 8 focused hours; incremental over V1.0)*
- **Rule:** Ship V1.5 items strictly based on **observed V1.0 beta friction**, never before Stage 0–3 V1.0 exit gates pass.

---

## 1. Complete V1.5 Feature Scope (13 Features)

| Feature ID | Feature Name | Previous Stage | Priority | Complexity | Dependencies | Est. Effort | Summary |
|---|---|---|---|---|---|---|---:|
| **`F-009`** | **Advanced Linked & Partial Refunds** | V1.0 → **V1.5** | P1 | High | `F-003`, `F-008` | 1.5–2.5 d | Multi-line linked refunds, refundable caps, cross-cycle negative credits (`SCR-008`, `RULE-006`, DB `v2`). |
| **`F-015`** | **Daily Spending Allowance & Scheduled Bill Reservations** | V1.0 → **V1.5** | P1 | Medium | `F-013`, `F-010` | 1.5–2.0 d | `max(0, remaining - unpaid) ~/ daysLeft`, `schedules`/`occurrences` tables, atomic bill clearing (`RULE-010`). |
| `F-021` | Proportional Remainder Split (Hamilton) | V1.5 | P2 | Low | `F-008`, `OD-07` | 0.5–1.0 d | Distribute tax/discount via largest-remainder with stable tie-breaking. |
| `F-022` | 2-Level Nested Subcategories UI | V1.5 | P2 | Medium | `F-005` | 1.5–2.0 d | Expose nullable `parent_id` (DB `v2`) in picker & roll-up reports. |
| `F-023` | Optional Per-Category Budget Rollover | V1.5 | P2 | Medium | `F-013`, `F-014` | 2.0 d | Opt-in `carry_minor` (DB `v2`) carrying unspent/overspent category balance. |
| `F-024` | Smart Merchant Category Suggestions | V1.5 | P2 | Low | `F-007` | 1.0 d | Non-destructive last-used category pre-fill chip per merchant. |
| `F-025` | Quick Entry Templates & Shortcuts | V1.5 | P2 | Low | `F-007` | 1.0 d | Saved presets for frequent routine coffee/commute/bill entries. |
| `F-026` | CSV Import with 3-Pass Deduplication | V1.5 | P2 | High | `F-003`, `F-019` | 3.0–4.0 d | Preview + `imported_id` → `±7d` fuzzy+payee → `±7d` fuzzy match review. |
| `F-027` | Statement Reconciliation Locks | V1.5 | P2 | Medium | `F-011`, `F-026` | 1.5 d | `cleared` / `reconciled` flags locking matched rows from accidental edits. |
| `F-028` | Equal-Elapsed-Period Comparisons & Savings Rate | V1.5 | P2 | Low | `F-016`, `F-017` | 1.0 d | Fair MTD vs prior elapsed days + zero-income guard (`RULE-011`). |
| `F-030` | Spending & Scheduled Bills Calendar View | V1.5 | P2 | Medium | `F-015` | 2.0 d | Month grid showing due dates, paid bills, and daily spending. |
| `F-031` | Android Home Screen Widgets | V1.5 | P3 | Medium | `F-015`, `F-018` | 2.0–3.0 d | Quick Add launcher & privacy-aware glance widget. |
| **`F-038`** | **Recurring Expense & Subscription Management** | V2.0+ → **V1.5** | P2 | Medium | `F-015` | 2.0–3.0 d | Dedicated recurring hub, annual amortized cost, renewal alerts. |

### Deferred V1.0 Sub-Capabilities Tracked in V1.5
- **Advanced / configurable budget alerts & local reminders** (`flutter_local_notifications`, `timezone`, `flutter_timezone`, `POST_NOTIFICATIONS`, `TST-006`).
- **Freeform transaction tags** (`tags` & `event_tags` tables in DB `v2`).
- **Dashboard customization** (optional reorder/hide summary cards).
- **Lightweight CSV export** (pending `OD-12`: if deferred from V1.0, ships with `F-026`).

---

## 2. Changes vs. Prior V1.5 Plan

- **Promoted to V1.0:** `F-029` Dark Theme (now part of core MVP per user decision).
- **Deferred from V1.0 into V1.5:** `F-009` Advanced Linked & Partial Refunds, `F-015` Daily Spending Allowance & Scheduled Bill Reservations.
- **Pulled from V2.0+ into V1.5:** `F-038` Recurring Expense & Subscription Management.
- **Recommended for Removal:** `F-032` Batch Split & Edit Enhancements (high invariant risk, low personal-tracker value).

---

## 3. Prioritized Implementation Waves

```mermaid
flowchart LR
    W1["Wave 1.5A: Refunds, Bills & Entry Speed<br/>F-009, F-015, F-021, F-024, F-025 (5.5-7.5d)"]
    W2["Wave 1.5B: Recurring, Subcategories & Insights<br/>F-038, F-022, F-023, F-028, F-030 (8.5-10.0d)"]
    W3["Wave 1.5C: Import, Locks & Widgets<br/>F-026, F-027, F-031 (6.5-8.5d)"]

    W1 --> W2 --> W3
```

| Wave | Features | Effort | Entry Gate |
|---|---|---:|---|
| **1.5A** | `F-009`, `F-015`, `F-021`, `F-024`, `F-025` | 5.5–7.5 d | V1.0 shipped + DB `v2` migration tests + `OD-07` |
| **1.5B** | `F-038`, `F-022`, `F-023`, `F-028`, `F-030` | 8.5–10.0 d | `F-015` stable + beta demand |
| **1.5C** | `F-026`, `F-027`, `F-031` | 6.5–8.5 d | `F-019` backup verified in field |
| **Total V1.5** | **13 Features** | **20.5–26.0 d** | — |
