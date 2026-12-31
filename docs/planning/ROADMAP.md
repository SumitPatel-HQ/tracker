# ROADMAP.md — Mindful Spend Phased Development Roadmap (Revised)

- **Date:** 2026-12-31
- **Planning Basis:** Solo developer, Android-first, Flutter + Dart single runtime.
- **Current Position:** **Documentation Restructured — Ready for Approval.** Zero application code exists.

---

## 1. Version-Wise Phased Timeline

```mermaid
flowchart LR
    S0["Stage 0: SDK & Security Proof<br/>TKT-001..TKT-004 (2-4d buffer)"]
    M1["V1.0 Stage 1: Ledger & Simplified DB<br/>TKT-005..TKT-008 (6.0-8.5d)"]
    M2["V1.0 Stage 2: UI, Splits, Budgets & Charts<br/>TKT-009..TKT-015 (11.5-16.0d)"]
    M3["V1.0 Stage 3: Privacy, Backup & Themes<br/>TKT-016..TKT-020 (8.5-12.0d)"]
    V15["V1.5: Advanced Improvements<br/>13 Features (20.5-26.0d)"]
    V20["V2.0+: Future Possibilities<br/>8 Features (44+d, Optional)"]

    S0 --> M1 --> M2 --> M3 --> V15 --> V20
```

> [!NOTE]
> Conversion rule: **1 dev day = 8 focused engineering hours.** Do **not** accept real user data until **all Stage 0 gates (`G-01`–`G-06`)** pass on the Galaxy A16.

---

## 2. Milestones & Exit Criteria

| Milestone | Scope | Solo-Dev Effort | Entry Gate | Exit Gate |
|---|---|---:|---|---|
| **M0 · Foundation Proof** | `TKT-001`–`TKT-004`, `TKT-003b`, `TKT-003c` | 2.0–4.0 d *(separate buffer)* | `OD-08`, `OD-02` | **All `G-01`–`G-06` passed** on Galaxy A16 |
| **M1 · Core Ledger Engine** | `TKT-005`–`TKT-008` (`F-002`, `F-003`, `F-008`, `F-010` core) | 6.0–8.5 d | M0 passed | `T01`–`T04`, `T06`, `E01`–`E02`, `E06`–`E09`, `E11`–`E13` pass |
| **M2 · Daily-Use Alpha** | `TKT-009`–`TKT-015` (4 tabs, Quick Add, **Split Editor**, Budget, `fl_chart`) | 11.5–16.0 d | M1 + `OD-01`, `OD-03`, `OD-04`, `OD-06` | `CH-01`–`CH-07` pass; splits & transfers exact |
| **M3 · V1.0 Core MVP** | `TKT-016`–`TKT-020` (`F-018`–`F-020`, **`F-029` Dark Theme**) | 8.5–12.0 d | M2 + `OD-05`, `OD-10`–`OD-12` | `T09` restore, `T10` (`320dp`/`2.0x`/light+dark), zero `INTERNET` |
| **M4 · V1.5 Improvements** | 13 features (`F-009`, `F-015`, `F-021`–`F-028`, `F-030`, `F-031`, `F-038`) | 20.5–26.0 d | Real V1.0 usage feedback | DB `v2` migrations & tests pass |
| **M5 · V2.0+ Possibilities** | 8 features (optional, not committed) | 44.0 d floor | Written demand + ADRs | Per-feature privacy/security review |

---

## 3. Feature Dependency Graph (Core V1.0 + Key V1.5 Links)

```mermaid
flowchart TD
    S0["Stage 0: TKT-003 sqlite3mc"] --> F002["F-002 Encrypted Drift"]
    F002 --> F003["F-003 Minor-Unit Schema (10 Tables)"]
    F003 --> F001["F-001 Onboarding"]
    F003 --> F004["F-004 Cash & Bank Accounts"]
    F003 --> F005["F-005 Flat Categories"]
    F001 --> F006["F-006 One UI Nav Shell"]
    F004 --> F007["F-007 Quick Add"]
    F005 --> F007
    F006 --> F007
    F007 --> F008["F-008 Split Editor (Mandatory)"]
    F004 --> F010["F-010 Internal Transfers"]
    F008 --> F011["F-011 History & Void/Undo"]
    F010 --> F011
    F003 --> F013["F-013 Clamped Cycles"]
    F013 --> F014["F-014 Category Caps"]
    F011 --> F012["F-012 Dashboard"]
    F013 --> F012
    F011 --> F016["F-016 Trend LineChart"]
    F011 --> F017["F-017 Category PieChart"]
    F002 --> F018["F-018 Lock & FLAG_SECURE"]
    F003 --> F019["F-019 Encrypted Backup"]
    F006 --> F020["F-020 Settings & Light Theme"]
    F014 --> F020
    F020 --> F029["F-029 Dark Theme (V1.0)"]
    F008 -.->|"V1.5"| F009["F-009 Linked Refunds"]
    F013 -.->|"V1.5"| F015["F-015 Daily Allowance & Bills"]
    F015 -.->|"V1.5"| F038["F-038 Recurring & Subscriptions"]
    F008 -.->|"V1.5"| F021["F-021 Hamilton Split"]
    F019 -.->|"V1.5"| F026["F-026 CSV Import"]
    F026 -.->|"V1.5"| F027["F-027 Reconcile Locks"]
    F042["V2.0+: F-042 E2EE Sync"] -.-> F043["V2.0+: F-043 Shared"]
```

---

## 4. Priority × Complexity Matrix (All 44 Canonical IDs)

| Priority | Low Complexity | Medium Complexity | High Complexity |
|---|---|---|---|
| **P0 (V1.0 Core)** | `F-001`, `F-004`, `F-005`, `F-012` | `F-003`, `F-006`, `F-007`, `F-010`, `F-011`, `F-013`, `F-018` | `F-002`, `F-008` *(Mandatory)*, `F-019` |
| **P1 (V1.0 Complete + Key V1.5)** | `F-014` | `F-016`, `F-017`, `F-020`, **`F-029`** *(V1.0)*, `F-015` *(V1.5)* | `F-009` *(V1.5)* |
| **P2 (V1.5 Value Polish)** | `F-021`, `F-024`, `F-025`, `F-028` | `F-022`, `F-023`, `F-027`, `F-030`, `F-038` | `F-026` |
| **P3 (V2.0+ / Widgets)** | — | `F-031` *(V1.5)*, `F-035` | `F-034`, `F-036`, `F-037`, `F-039`, `F-040`, `F-042`, `F-043` |
| **Removed (Recommended)** | — | `F-032`, `F-044` | `F-033`, `F-041` |

---

## 5. Effort Summary by Stage

| Stage | Feature Count | Min Days | Max Days | Notes |
|---|---:|---:|---:|---|
| *Stage 0 Buffer (separate gate)* | *`G-01`–`G-06`* | *2.0 d* | *4.0 d* | Galaxy A16 proofs |
| **V1.0 — Core MVP** | **19** | **26.0 d** | **36.5 d** | Down from 30.25–40.25 d; **adds Dark Theme (`F-029`)**; equals M1+M2+M3 |
| **V1.5 — Advanced Improvements** | **13** | **20.5 d** | **26.0 d** | Includes deferred `F-009`, `F-015` & pulled `F-038` |
| **V2.0+ — Future Possibilities** | **8** | **44.0 d** | **59+ d (open-ended)** | Not committed (`10+` and `8+` items unbounded) |
| **Removed (Recommended)** | **4** | `0 d` | `0 d` | `F-032`, `F-033`, `F-041`, `F-044` |
| **Total Canonical IDs** | **44** | — | — | Zero IDs dropped or renumbered |
