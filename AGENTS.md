# AGENTS.md — Mindful Spend (Implementation Rules)

Instructions for coding agents implementing **Mindful Spend**, an Android-first, local-only personal expense tracker built with a single **Flutter + Dart** runtime.

---

## 1. Current Phase & Status

- **Current Phase:** **MVP Scope Restructuring complete (2026-12-31).** **Zero application code exists.**
- **Implementation Status:** **Pending** user approval and Stage 0 prototype (`TKT-001`–`TKT-004`).
- **Rule:** Do **not** skip Stage 0 gates (`G-01`–`G-06`: `sqlite3mc` build hook proof on Windows→Android, `pubspec.lock` resolution, encryption-at-rest header test, restore/rollback proof on Galaxy A16) before accepting real user data.
- **Do not** start V1.5 or V2.0+ implementation during V1.0.

---

## 2. Future Implementation Team Roles

| Agent | Responsibility |
|---|---|
| **GPT Astra** | Primary frontend developer, design implementation, and application integration (retains final integration ownership; creates independent threads when needed). |
| **Helium (Antigravity)** | Supporting agent for financial logic, database schema/migrations, architecture, and complex technical tasks. |
| **Muse Ember 1.1 Free (OpenCode)** | Supporting agent for isolated components, utilities, testing, and code review. |

---

## 3. Source Precedence (Highest to Lowest)

When two documents conflict, follow this order and report the conflict before coding:

1. **Explicit User Decisions** (logged in [`docs/RESEARCH.md`](docs/RESEARCH.md) §4 and [`PROGRESS.md`](PROGRESS.md) §2).
2. **Financial Contract** — [`docs/FINANCIAL_LOGIC.md`](docs/FINANCIAL_LOGIC.md) (`RULE-001`–`RULE-012`, V1.0 rules in §1). *Never duplicate divergent formulas in code comments, widgets, or tests.*
3. **Requirements & Data Schema** — [`docs/PRD.md`](docs/PRD.md), [`docs/SRD.md`](docs/SRD.md), [`docs/DATABASE.md`](docs/DATABASE.md).
4. **Architecture & Visual Contracts** — [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md), [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md), [`docs/SCREEN_SPECIFICATIONS.md`](docs/SCREEN_SPECIFICATIONS.md).
5. **Implementation & Test Plan** — [`docs/TECH_STACK.md`](docs/TECH_STACK.md), [`docs/IMPLEMENTATION_GUIDE.md`](docs/IMPLEMENTATION_GUIDE.md), [`docs/TESTING.md`](docs/TESTING.md).
6. **Raw Research & Mockups** — `docs/audit/01`–`07`, `docs/MINDFUL_SPEND_AUDIT.md`, `deisgn_insop/DESIGN.md`, `deisgn_insop/*.png` (read-only evidence; known PNG bugs are superseded by `DESIGN_SYSTEM.md`).

---

## 4. Hard Technical Boundaries

- **Single runtime:** Flutter + Dart only. **Never** add Expo, React Native, WebViews for charts, or a second chart library. Use `fl_chart`.
- **No floating-point money:** Store and calculate all currency amounts as **integer minor units** (`int` paise for INR). Convert to `double` **only** at chart/display formatting boundaries.
- **No business math in UI:** Widgets and chart painters receive pre-computed, immutable projections. All accounting rules live in pure Dart (`lib/domain/`) with zero Flutter/Drift imports.
- **Mandatory V1.0 Split Transactions (`F-008`):** Retain manual allocation, live remaining, assign remainder, even split, split editing, exact validation, duplicate-count prevention, and atomic DB ops. Do **not** add proportional distribution in V1.0.
- **No unused deferred infrastructure:** Do **not** create tables, columns, services, or packages exclusively required by deferred V1.5/V2.0+ features (`tags`, `schedules`, `occurrences`, linked `refund` columns, `flutter_local_notifications`, `timezone`, `flutter_timezone`).
- **Normalized atomic writes:** Every purchase, income, transfer, and edit runs inside a single Drift transaction with `PRAGMA foreign_keys = ON`. Reject unbalanced splits (`sum(allocations) != abs(event_amount)`) inside the transaction.
- **No partial transfer deletes or hard category cascades:** Transfers are 1 `Event` + 2 opposite `Posting` rows. Archive referenced accounts/categories. Use atomic void + Undo snackbar.
- **No network in release:** Do **not** add `android.permission.INTERNET` to `android/app/src/main/AndroidManifest.xml`. Verify the merged release manifest before shipping.
- **No EOL SQLite packages:** Do **not** add `sqlite3_flutter_libs` (`0.6.0+eol`) or `sqlcipher_flutter_libs` (`0.7.0+eol`). Use `sqlite3` v3.x build hooks (`source: sqlite3mc`) per [`docs/TECH_STACK.md`](docs/TECH_STACK.md).

---

## 5. Change Boundaries & Protected Files

- Do **not** modify `docs/HELIUM_ORCHESTRATION.md`, `docs/MINDFUL_SPEND_AUDIT.md`, `docs/audit/*`, or `deisgn_insop/*` unless explicitly asked by Sumit.
- Do **not** copy code, icons, screenshots, or assets from `jameskokoska/Cashew`, `actualbudget/actual`, or `imaNNeo/fl_chart`. All code must be independently written.
- Keep commits/PRs scoped to one ticket (`TKT-xxx`) from [`docs/IMPLEMENTATION_GUIDE.md`](docs/IMPLEMENTATION_GUIDE.md). Update [`PROGRESS.md`](PROGRESS.md) in the same change.
- Never hardcode secrets, encryption keys, passphrases, or mock credentials.

---

## 6. Logging & Privacy Hygiene

- Never log monetary amounts, merchant names, notes, category names, backup payloads, DEKs, passphrases, or biometric errors containing user data in release builds (`kReleaseMode`).
- Use synthetic INR datasets from [`docs/TESTING.md`](docs/TESTING.md). Never commit real bank statements or personal transaction exports.

---

## 7. Verification Checklist Before Marking a Ticket Done

1. Run `flutter analyze` — zero errors or new warnings.
2. Run pure-Dart domain tests (`dart test test/domain/`) — V1.0 suite passes where relevant.
3. Run Drift DB / widget / golden tests covering the ticket's linked `F-xxx` and `FR-xxx` IDs.
4. For Stage 0 & Stage 3 tickets touching encryption, backups, lock screen, themes, or layout, verify on a **physical Android device** (Galaxy A16 + compact `320dp` viewport / `2.0x` font scale).
5. Update [`PROGRESS.md`](PROGRESS.md) with actual command output status. **Never** mark a test as passed unless it was actually executed.

---

## Agent skills

### Issue tracker

Issues and specs live as local markdown under `.scratch/<feature>/`. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`) recorded as `Status:` in local tickets. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` + `docs/adr/` at the repo root (created lazily), alongside the existing canonical docs in `docs/`. See `docs/agents/domain.md`.
