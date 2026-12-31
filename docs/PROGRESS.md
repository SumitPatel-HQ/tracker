# PROGRESS.md — Mindful Spend

Last updated: **2026-12-31** · Working name: **Mindful Spend** · Runtime: **Flutter + Dart (Android-first)**

> [!IMPORTANT]
> **Status honesty:** Research, documentation, and **MVP Scope Restructuring** are complete. **Zero application code exists.** Every implementation ticket, package lockfile, build gate, and runtime test is **PENDING / UNEXECUTED**.

---

## 1. Research & Documentation Waves

| Wave | Thread / Owner | Model | Deliverable | Execution Status | Notes |
|---|---|---|---|---|---|
| Wave 1 | H1 · Cashew UI | Gemini Helium (`antigravity`) | [`docs/audit/01-cashew-ui.md`](docs/audit/01-cashew-ui.md) | **Done** (static) | Commit `9cfbe50c16d95429891d44faf5f2c77a3abdb93b` |
| Wave 1 | H2 · Cashew Money | Gemini Helium (`antigravity`) | [`docs/audit/02-cashew-money.md`](docs/audit/02-cashew-money.md) | **Done** (static) | Schema v46; confirmed no multi-category splits |
| Wave 1 | H3 · Actual Money | Gemini Helium (`antigravity`) | [`docs/audit/03-actual-money.md`](docs/audit/03-actual-money.md) | **Done** (static) | Commit `4a53775f8c89a9fc1e77ea94d1a5467213394d4e` |
| Wave 1 | H4 · Flutter Charts | Gemini Helium (`antigravity`) | [`docs/audit/04-charts.md`](docs/audit/04-charts.md) | **Done** (static) | `fl_chart 1.3.2` @ `709fe5789f859680098764fd124abe41b06b3673` |
| Wave 1 | H5 · User Design & Flows | Gemini Helium (`antigravity`) | [`docs/audit/05-screens.md`](docs/audit/05-screens.md) | **Done** (static) | `deisgn_insop/DESIGN.md` + 6 `.png` files |
| Wave 1 | H6 · Platform & Security | Gemini Helium (`antigravity`) | [`docs/audit/06-platform.md`](docs/audit/06-platform.md) | **Done** (static) | Workspace empty; `sqlite3mc` build hooks identified |
| Wave 2 | H7 · Reconciliation | Gemini Helium (`antigravity`) | [`docs/audit/07-reconciliation.md`](docs/audit/07-reconciliation.md) | **Done** (paper-verified) | 16 contradictions resolved/logged |
| Wave 3 | Docs Owner (Phase A + B) | Gemini Helium (`antigravity`) | 18 docs + `DOCS_INDEX.md` | **Done** (authored) | Superseded by Wave 4 restructuring |
| Gate | Independent Review | GPT-6.2 Sol (`codex`) | Review findings + Wave 3 repair pass | **Done** (repaired) | All findings addressed |
| **Wave 4** | **MVP Scope Restructuring** | **Gemini Helium (`antigravity`)** | **19 indexed docs restructured (`19` V1.0 / `13` V1.5 / `8` V2.0+ / `4` Removed)** | **Done** (authored + verified) | Simplified schema (14→10 tables), Dark Theme promoted to V1.0, Splits kept mandatory; stale `docs/PROGRESS.md` removed |
| **Gate 2** | **Traceability & Scope Reviews** | **Muse Ember 1.1 Free + GPT-6.2 Sol** | Read-only audits + fix pass | **Done** (repaired) | Effort sums (`26.0–36.5 d`), `docs/audit/` links, restore swap recovery, split/budget boundaries fixed |

---

## 2. Open Product Decisions (Sumit Approval Needed)

| ID | Decision | Proposed Default | Impact / Blocks | Status |
|---|---|---|---|---|
| `OD-01` | Insights line chart stroke color | Sage `#4D6450` stroke (light) / `#8FA891` (dark) + Amber `#FFC255` peak marker | Visual identity (`SCR-006`) | **Open** |
| `OD-02` | Dark-mode hex token approval | Candidate ramp (`#141914`/`#1D241E`/`#242B24`/`#2E372F`) | **Blocks V1.0 `TKT-004` / `F-029`** | **Open** |
| `OD-03` | Default budget status threshold `T` | `80%` (`On Track` / `Nearing Limit` / `Over Budget`) | `F-014` (`SCR-005`) | **Open** |
| `OD-04` | V1.0 flat categories only (no tags/subcategories) | Flat custom categories + `Uncategorized` in V1.0 (`parent_id` & tags in V1.5) | `F-005`, `F-022` | **Open** |
| `OD-05` | `FLAG_SECURE` user toggle | Default ON; allow explicit opt-out toggle with privacy warning | `F-018` (`SCR-009`) | **Open** |
| `OD-06` | Bell icon destination | Hidden in V1.0 until alerts ship in V1.5 | `F-012` (`SCR-002`) | **Open** |
| `OD-07` | Proportional split algorithm (V1.5) | Hamilton largest-remainder with stable-order tie-breaking | `F-021` (V1.5) | **Open** |
| `OD-08` | External legacy data/code check | Confirm no repo/data outside `D:\LearningHub\Projects\AndroidIOS_Projects\expencetracker` | Stage 0 close | **Open** |
| `OD-09` | iOS roadmap & monetization | Android-only; no monetization (`F-044` recommended for removal) | Scope | **Open** |
| `OD-10` | **V1.0 simple refund handling** | Option A: record as `Income` with note; Option B: edit original purchase downward; Option C: pull minimal single-line refund into V1.0 | `F-009` deferral | **Open** |
| `OD-11` | **Manual `credit_card` account kind in V1.0** | Strictly `bank` & `cash` in V1.0 (or keep simple manual card balance + transfer repayment) | **Blocks `TKT-006`** (`F-004`, `F-010`, `DATABASE.md`) | **Open** |
| `OD-12` | **Read-only CSV export in V1.0** | Defer to V1.5 with CSV import (`F-026`) to drop `csv` dep from V1.0 (or keep optional export) | `F-019`, `TECH_STACK.md` | **Open** |

---

## 3. Implementation Ticket Checklist (ALL Pending — Do Not Start Until Approved)

Tickets are specified in detail in [`docs/IMPLEMENTATION_GUIDE.md`](docs/IMPLEMENTATION_GUIDE.md).

### Stage 0 · Inventory, SDK & Security Proof (`G-01`–`G-06`)
- [ ] `TKT-001` — Workspace inventory sign-off (`OD-08`) & Flutter Android scaffold (`no INTERNET`)
- [ ] `TKT-002` — Pruned V1.0 package resolution (`pubspec.yaml` + `pubspec.lock`) & license audit
- [ ] `TKT-003` — `sqlite3mc` build hook + `flutter_secure_storage` DEK prototype on Galaxy A16
- [ ] `TKT-003b` — Synthetic-data lock (`G-04`) + encrypted staging restore/rollback (`G-05`) on Galaxy A16
- [ ] `TKT-003c` — Merged release manifest & backup exclusion audit (`G-06`)
- [ ] `TKT-004` — Design token theme (light + dark, `F-029`, `OD-02`) + bundled Manrope & Hanken Grotesk fonts

### Stage 1 · Pure-Dart Ledger Engine & Simplified Encrypted Database (10 Tables)
- [ ] `TKT-005` — Pure-Dart domain models & V1.0 rules (`RULE-001`–`005`, `007`–`009`, `011`–`012`)
- [ ] `TKT-006` — Simplified Drift schema (`v1`, 10 tables, 5 indexes), FK enforcement & migration harness
- [ ] `TKT-007` — Atomic ledger use cases (opening, purchase, split, income, transfer, void + Undo, archive)
- [ ] `TKT-008` — V1.0 domain & DB regression suite (`T01`–`T04`, `T06`, `E01`–`E02`, `E06`–`E09`, `E11`)

### Stage 2 · Daily-Use UI Shell, Entry Flows, Budgets & Charts
- [ ] `TKT-009` — Onboarding (`SCR-001`), Accounts/Categories UI (`SCR-010`) + One UI floating capsule & `+` (`F-006`)
- [ ] `TKT-010` — Quick Add sheet (`SCR-003`) with inline keypad, account chip, recent categories & fixed Save
- [ ] `TKT-011` — Mandatory Multi-category Split Receipt Editor (`SCR-004`)
- [ ] `TKT-012` — History (`SCR-007`): grouping, search, basic filters, edit/split-edit, atomic void + Undo
- [ ] `TKT-013` — Budget (`SCR-005`): clamped cycles, total cap, category caps, simple status bands (`T = 80%`)
- [ ] `TKT-014` — Dashboard / Home (`SCR-002`): single-query hero (spend, budget remaining, owned balance), recent activity
- [ ] `TKT-015` — Insights (`SCR-006`): `fl_chart` `LineChart` & `PieChart` adapters, semantics, drill-down (`CH-01`–`CH-07`)

### Stage 3 · Beta Hardening, Privacy, Backup Recovery, Themes & Accessibility
- [ ] `TKT-016` — `local_auth` lock curtain (`SCR-012`), timeout, `FLAG_SECURE`, Android backup exclusion XML
- [ ] `TKT-017` — Versioned encrypted backup (`Argon2id` + `XChaCha20-Poly1305`), staged atomic restore & rollback (`T09`)
- [ ] `TKT-018` — Essential Settings (`SCR-009`, light/dark/system theme toggle, M3 sage switches) & Local Tools polish
- [ ] `TKT-019` — Accessibility, `320dp` layout, `2.0x` font scale, light + dark goldens & TalkBack audit (`T10`)
- [ ] `TKT-020` — Release-manifest no-network check, CI workflow & Galaxy A16 readiness verification

---

## 4. Test Execution Status

- Pure-Dart Domain Tests: **Not executed** (paper-verified only in `audit/07-reconciliation.md`)
- Database & Migration Tests: **Not executed**
- Widget & Golden Tests (`CH-01`–`CH-07`, `T10`): **Not executed**
- On-Device Integration / Recovery / Privacy Tests (`T09`, Galaxy A16): **Not executed**
