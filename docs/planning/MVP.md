# MVP.md — Mindful Spend V1.0 Core MVP Contract

- **Date:** 2026-12-31 (Restructured Focused Scope)
- **Stage:** **`V1.0 — Core MVP`** — **19 Canonical Features** (`F-001`–`F-008`, `F-010`–`F-014`, `F-016`–`F-020`, **`F-029`**)
- **Estimated Solo-Dev Effort:** **`26.0–36.5 dev days`** *(1 dev day = 8 focused hours; excludes Stage 0 buffer of `2.0–4.0 d`)*
- **Platform:** Android-first, single **Flutter + Dart** runtime, local-only encrypted ledger
- **Status:** **Specification complete / zero application code exists.** All tests are **planned / unexecuted**.
- **Source of truth:** [`docs/PRD.md`](../PRD.md) · [`docs/FINANCIAL_LOGIC.md`](../FINANCIAL_LOGIC.md) · [`docs/SRD.md`](../SRD.md) · [`docs/DATABASE.md`](../DATABASE.md) · [`docs/IMPLEMENTATION_GUIDE.md`](../IMPLEMENTATION_GUIDE.md)

---

## 1. MVP Goal

Ship a calm, focused, offline-first **personal expense tracker** that nails everyday money tracking and multi-category split receipts without platform bloat:

> Record one real payment in seconds, split it across multiple categories accurately (with zero duplicate counting and exact integer-paise validation), manage cash/bank accounts and monthly/category budgets, see calm `fl_chart` spending insights in light or dark mode, and keep everything encrypted and recoverable on-device.

---

## 2. Complete V1.0 Feature Scope (19 Features)

| Feature ID | Feature Name | Action | Priority | Complexity | Dependencies | Est. Effort |
|---|---|---|---|---|---|---:|
| `F-001` | Local-Only First-Run Onboarding | Retained (Simple) | P0 | Low | `F-002`, `F-003` | 0.75–1.25 d |
| `F-002` | Encrypted Drift + `sqlite3mc` Ledger Engine | Retained | P0 | High | Stage 0 `TKT-003` | 2.0–4.0 d |
| `F-003` | Integer Minor-Unit Schema (10 Tables) | **Simplified** | P0 | Medium | `F-002` | 1.5–2.0 d |
| `F-004` | Manual Cash & Bank Accounts & Archiving | **Simplified** | P0 | Low | `F-003` | 1.0–1.5 d |
| `F-005` | Flat Custom Categories & Uncategorized | **Simplified** | P0 | Low | `F-003` | 0.75–1.25 d |
| `F-006` | One UI Floating Navigation Shell & Detached `+` | Retained | P0 | Medium | `F-001` | 1.0–2.0 d |
| `F-007` | Single-Sheet Quick Add | **Simplified** | P0 | Medium | `F-003`–`F-006` | 2.0–3.0 d |
| `F-008` | **Multi-Category Split Receipt Editor** | **Mandatory** | P0 | High | `F-003`, `F-007` | 2.0–3.0 d |
| `F-010` | Atomic Two-Leg Internal Transfers | Retained | P0 | Medium | `F-003`, `F-004` | 1.0 d |
| `F-011` | History, Search, Basic Filters, Edit & Void + Undo | **Simplified** | P0 | Medium | `F-007`, `F-008`, `F-010` | 1.5–2.0 d |
| `F-012` | Dashboard (Home) Summary | **Simplified** | P0 | Low | `F-011`, `F-013` | 1.0 d |
| `F-013` | Clamped Monthly Budget Cycles & Total Limit | Retained | P0 | Medium | `F-003` | 1.0–1.5 d |
| `F-014` | Category Caps & Simple Status Indicators | **Simplified** | P1 | Low | `F-013` | 0.5–1.0 d |
| `F-016` | Insights Spending Trend (`fl_chart` `LineChart`) | **Simplified** | P1 | Medium | `F-011`, `fl_chart` | 1.5 d |
| `F-017` | Insights Category Ring (`fl_chart` `PieChart`) | **Simplified** | P1 | Medium | `F-011`, `fl_chart` | 1.5 d |
| `F-018` | Lock Gate, `FLAG_SECURE` & Backup Exclusion | Retained | P0 | Medium | `F-002` | 1.5 d |
| `F-019` | Encrypted Backup & Staged Atomic Restore | **Simplified** | P0 | High | `F-002`, `F-003` | 3.0–4.0 d |
| `F-020` | Essential Settings, Local Tools & Light Theme | **Simplified** | P1 | Low–Med | `F-006`, `F-014` | 1.0–1.5 d |
| **`F-029`** | **Dark Theme (Candidate Palette, `OD-02` Pending)** | **Promoted → V1.0** | P1 | Medium | `OD-02`, `F-020` | 1.5–2.0 d |

---

## 3. Mandatory Split Transactions Example (`F-008`)

Single payment of **₹2,450.00** (`245000` paise) allocated across 3 categories:
- Groceries: `₹1,600.00` (`160000`)
- Household: `₹650.00` (`65000`)
- Personal care: `₹200.00` (`20000`)

```mermaid
sequenceDiagram
    actor User
    participant QA as "Quick Add (SCR-003)"
    participant SE as "Split Editor (SCR-004)"
    participant DB as "Drift Transaction"

    User->>QA: Enter 2450.00 on Bank, tap Split
    QA->>SE: Open with total 245000 paise
    User->>SE: Groceries 1600.00, Household 650.00
    SE-->>User: Live banner "₹200.00 remaining"
    User->>SE: Add Personal Care, tap Assign remainder
    SE-->>User: Banner "Balanced ✓" (Save enabled)
    User->>SE: Tap Save split
    SE->>DB: BEGIN -> 1 Event + 1 Posting (-245000) + 3 Allocations -> COMMIT
    DB-->>User: Bank ₹7,550.00, Spend ₹2,450.00, Remaining ₹5,550.00
```

Retains: manual category allocation, live remaining amount, assign remainder, even split (`[3334, 3333, 3333]` for `₹100/3`), split editing, exact monetary validation (`±₹0.01` rejected), duplicate-count prevention, atomic DB transactions. **No proportional split algorithm in V1.0.**

---

## 4. V1.0 Screen Inventory (11 Active Screens)

| Screen ID | Route | Name | Floating Nav + `+`? |
|---|---|---|---|
| `SCR-001` | `/onboarding` | First-Run Setup | No |
| `SCR-002` | `/home` | Dashboard (Home) | Yes |
| `SCR-003` | `/quick-add` | Quick Add Sheet | No |
| `SCR-004` | `/quick-add/split` | Split Receipt Editor (Mandatory) | No |
| `SCR-005` | `/budget` | Budget | Yes |
| `SCR-006` | `/insights` | Insights (`fl_chart`) | Yes |
| `SCR-007` | `/history` | History & Search | Yes |
| `SCR-009` | `/settings` | Settings (Light / Dark / System theme) | No |
| `SCR-010` | `/tools` | Profile / Local Tools | No |
| `SCR-011` | `/data` | Backup & Restore | No |
| `SCR-012` | `/lock` | Biometric / PIN Curtain | No |

*Deferred to V1.5:* `SCR-008` Linked Refund (`/history/:id/refund`).

---

## 5. Exit Gates (Release Acceptance Criteria)

| Gate | Requirement | Verification |
|---|---|---|
| **Stage 0 (`G-01`–`G-06`)** | `pubspec.lock`, `sqlite3mc` Windows→Android hook build, 3-part encryption proof, `local_auth` + `FLAG_SECURE`, `T09` restore/rollback proof, zero `INTERNET` & `allowBackup="false"` | Physical **Galaxy A16** |
| **Domain & DB** | `T01`–`T04`, `T06`, `E01`–`E02`, `E06`–`E09`, `E11` pass; `flutter analyze` zero errors | Automated CI |
| **Charts & Layout** | `CH-01`–`CH-07`, `T10` pass (`320dp`, `2.0x` font scale, light & dark themes, IME open, TalkBack) | Widget, golden & A16 tests |
| **Key Sign-Offs** | `OD-02` dark-mode hex tokens approved before `TKT-004`; `OD-10`/`OD-11`/`OD-12` confirmed | Sumit sign-off |
