# Mindful Spend — Documentation Index

- **Working name:** Mindful Spend — Android-first, local-only, encrypted **personal expense tracker**
- **Runtime:** Flutter + Dart (single runtime; charts via `fl_chart`; Riverpod; Drift + `sqlite3mc`)
- **Status:** **MVP Scope Restructuring complete (2026-12-31)** · **Zero application code exists** · **Awaiting user approval before Astra implementation prompt**

> [!IMPORTANT]
> Every implementation ticket and test is **PENDING / UNEXECUTED**. Do **not** accept real user data until all Stage 0 gates (`G-01`–`G-06`) pass on the Galaxy A16. Live status is tracked only in [`PROGRESS.md`](PROGRESS.md).

## Scope Snapshot (All 44 Canonical IDs Preserved)

| Stage | Count | Feature IDs | Est. Solo-Dev Effort |
|---|---:|---|---:|
| **V1.0 — Core MVP** | **19** | `F-001`–`F-008`, `F-010`–`F-014`, `F-016`–`F-020`, **`F-029`** (Dark Theme) | **26.0–36.5 d** *(excl. 2–4 d Stage 0 buffer)* |
| **V1.5 — Advanced Improvements** | **13** | `F-009`, `F-015`, `F-021`–`F-028`, `F-030`, `F-031`, `F-038` | **20.5–26.0 d** |
| **V2.0+ — Future Possibilities** | **8** | `F-034`–`F-037`, `F-039`, `F-040`, `F-042`, `F-043` | **44.0 d floor** *(not committed)* |
| **Removed (Recommended)** | **4** | `F-032`, `F-033`, `F-041`, `F-044` | `0 d` |

## Repository Layout

| Location | What it is |
|---|---|
| [`AGENTS.md`](AGENTS.md) | Binding implementation rules, team roles (Astra / Helium / Muse Ember), source precedence |
| [`PROGRESS.md`](PROGRESS.md) | Live status, open decisions (`OD-01`–`OD-12`), ticket checklist (`TKT-001`–`TKT-020`), test status |
| [`docs/`](docs/) | 11 canonical specification documents (restructured for focused V1.0 MVP) |
| [`docs/planning/`](docs/planning/) | 5 scope & roadmap reports: MVP contract, V1.5 / V2.0+, roadmap, final restructuring report |
| [`docs/audit/`](docs/audit/) | **Read-only** Wave 1–2 research evidence (7 files), commit-pinned |
| [`docs/MINDFUL_SPEND_AUDIT.md`](docs/MINDFUL_SPEND_AUDIT.md) | **Read-only:** original product audit |
| [`docs/HELIUM_ORCHESTRATION.md`](docs/HELIUM_ORCHESTRATION.md) | **Read-only:** initial research orchestration brief |
| [`deisgn_insop/`](deisgn_insop/) | **Read-only:** original design mockups (`DESIGN.md` + 6 `.png` screens) |

### Core specs — [`docs/`](docs/)

| Doc | Defines |
|---|---|
| [`RESEARCH.md`](docs/RESEARCH.md) | Preserved research evidence ledger, restructured product decisions, open decisions |
| [`PRD.md`](docs/PRD.md) | 44 canonical features (`F-001`–`F-044`): 19 V1.0 / 13 V1.5 / 8 V2.0+ / 4 Removed |
| [`SRD.md`](docs/SRD.md) | Functional & non-functional requirements (active V1.0 vs preserved V1.5 IDs) |
| [`TECH_STACK.md`](docs/TECH_STACK.md) | Flutter/Dart selection, pruned V1.0 candidate packages, deferred packages, device proof gates |
| [`ARCHITECTURE.md`](docs/ARCHITECTURE.md) | Simplified layered architecture (pure-Dart domain at core), backup & error recovery |
| [`DATABASE.md`](docs/DATABASE.md) | Simplified Drift `v1` schema (**10 tables, 5 indexes**) + planned V1.5 `v2` preview |
| [`FINANCIAL_LOGIC.md`](docs/FINANCIAL_LOGIC.md) | **The money contract:** V1.0 rules separated from V1.5 future rules (integer paise) |
| [`DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md) | Sage & Amber tokens, **light + dark themes (`F-029`)**, WCAG AA rules, One UI nav geometry |
| [`SCREEN_SPECIFICATIONS.md`](docs/SCREEN_SPECIFICATIONS.md) | **11 active V1.0 screens** (`SCR-008` deferred to V1.5) |
| [`IMPLEMENTATION_GUIDE.md`](docs/IMPLEMENTATION_GUIDE.md) | Simplified ordered tickets `TKT-001`–`TKT-020` (+`003b`/`003c`) with team ownership |
| [`TESTING.md`](docs/TESTING.md) | Requirement-linked V1.0 tests (`T01`–`T04`, `T06`, `T08`–`T10`, `CH-01`–`07`) + preserved V1.5 tests |

### Planning & reports — [`docs/planning/`](docs/planning/)

| Doc | Scope |
|---|---|
| [`MVP.md`](docs/planning/MVP.md) | V1.0 Core MVP contract: 19 features, mandatory split flow, 11 screens, exit gates |
| [`ADVANCED_IMPROVEMENTS.md`](docs/planning/ADVANCED_IMPROVEMENTS.md) | V1.5 scope: 13 features in 3 waves (incl. deferred `F-009`, `F-015`, pulled `F-038`) |
| [`ADVANCED_FEATURES.md`](docs/planning/ADVANCED_FEATURES.md) | V2.0+ future possibilities: 8 features + 4 recommended removals |
| [`ROADMAP.md`](docs/planning/ROADMAP.md) | Revised milestones `M0`–`M5`, dependency graph, priority × complexity matrix, effort summary |
| [`FINAL_REPORT.md`](docs/planning/FINAL_REPORT.md) | Restructuring summary: before/after comparison, open decisions, readiness verdict |

## Conflict Rule & Protected Files

- When documents disagree, [`AGENTS.md`](AGENTS.md) §3 sets precedence. Report conflicts before coding.
- `docs/HELIUM_ORCHESTRATION.md`, `docs/MINDFUL_SPEND_AUDIT.md`, `docs/audit/*`, and `deisgn_insop/*` are protected read-only evidence — do not edit.
