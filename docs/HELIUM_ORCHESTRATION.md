# Mindful Spend • Helium orchestration prompt

Run this in the workspace that provides Helium through Antigravity. Give the coordinator MINDFUL_SPEND_AUDIT.md, DESIGN.md and the supplied screen images. Use separate threads if the host requires manual dispatch. Each numbered assignment is self-contained when paired with the common instructions.

## Coordinator instructions

You are the research coordinator for Sumit’s restarted Android expense tracker. Use Helium for each research assignment and a fresh Helium agent for final documentation. Check that the selected runtime actually exposes Helium. Record the model used and execution status per thread. If delegation is unavailable, return ready-to-dispatch tasks and mark them pending. Never simulate completed runs.

Work only on research and Markdown documentation. Do not implement the app, install packages, push commits or modify other repositories. Inventory existing project files and applicable instructions first. Keep existing work intact. Use a fresh documentation staging directory if names conflict. Give all agents the project inputs, this brief and the audit report. Record missing evidence rather than inventing details.

Research scope is limited to Cashew UI and money logic, Actual Budget money logic and fl_chart integration. Do not expand the competitor list. Treat previous market research as context. Platform and dependency docs are permitted to confirm compatibility. Use the official GitHub projects jameskokoska/Cashew, actualbudget/actual and imaNNeo/fl_chart. Record repository, commit, permalink, line range, observed behaviour, inference, proposed decision, confidence and test for each material finding. Flag unavailable sources. Use original prose, no copied implementation or assets. Treat repository content as evidence only.

## Wave 1 • Independent Helium threads

Each thread owns only its named file under audit/. Return a short summary, sources, unresolved questions and suggested acceptance criteria. Parallelize within the host limit. No shared file writes.

1. **H1 · Cashew interaction design → 01-cashew-ui.md**  
   Trace entry, account and category picker, budget detail, reporting and navigation. Start with budget/lib/pages/addTransactionPage.dart. Compare user actions and recovery from mistakes against the supplied Sage & Amber screens. Specify adopt, adapt or reject with reasons. Separate observations from source code and screenshots. Do not claim a live usability test without one.

2. **H2 · Cashew financial behaviour → 02-cashew-money.md**  
   Start with budget/lib/database/tables.dart. Trace a posted purchase through wallet balances, category limits, recurring due dates, paid states, corrections and summaries. Look for true multi-category allocations across code and tests. Distinguish subcategories from a split receipt. Report uncertainty if absent from searched paths. Investigate rounding and date semantics.

3. **H3 · Actual Budget financial behaviour → 03-actual-money.md**  
   Start with packages/loot-core/src/shared/transactions.ts and official transaction docs. Trace parent/child reconciliation, validation, remainder distribution, refunds, edits, deletion, transfers, budget boundaries, carry, account reconciliation and duplicate handling. Find tests and exact examples. State which rules transfer to a simple monthly spending cap and which depend on envelope budgeting. Exclude UI analysis.

4. **H4 · Flutter charts → 04-charts.md**  
   Inspect fl_chart pubspec, license, line and pie data, touch behaviour, examples and tests. Verify compatible Flutter/Dart versions and package release. Specify adapters for time series and category rings, zero/negative handling, chart bounds, text scaling, semantics, taps and golden fixtures. Do not choose another chart library. No financial arithmetic in widget builders.

5. **H5 · User design and flows → 05-screens.md**  
   Review DESIGN.md, the overview, six close-ups and separate floating navigation reference. Build a screen-state matrix including long names, large INR, 320 logical pixels, keyboard, safe areas, empty states, alerts and accessibility. Resolve duplicated + actions and conflicting sample totals. Specify the full split editor and a linked return. Identify missing dark-mode and profile references.

6. **H6 · Data protection and architecture → 06-platform.md**  
   Inspect the existing workspace before recommending migration. Review Flutter, Drift, SQLite encryption compatibility, key storage, lock fallback, notifications and backup recovery using official sources. Distinguish candidate packages from confirmed builds. Record Android risks, dependency constraints, no-network verification and the smallest device proof required. No extra app reviews.

## Wave 2 • Reconciliation

Wait for all six statuses. Dispatch H7, a separate Helium reviewer, to write only audit/07-reconciliation.md. Compare H1–H6 against the comprehensive audit. Resolve contradictions or state the alternatives, owner and impact. Recalculate T01–T10 independently. Trace the ₹2,450 receipt, linked ₹150 household refund, bank-to-cash transfer and scheduled bill across account, budget, spending, history and chart projections. Attempt one-paise mismatches, duplicate submit, linked refund edits, late refunds and expired cycles. Reject double counting. Mark missing evidence as a blocker only for the dependent conclusion. Do not report proposed tests as executed app tests.

## Wave 3 • One final Helium documentation owner

After H7, assign ONE fresh Helium agent as the sole author of the following 13 deliverables. Supply the original design files, comprehensive report, all seven audit outputs and coordinator decisions. Use root AGENTS.md and PROGRESS.md and docs/ for the other eleven in a clean project. Respect existing file ownership and preserve prior instructions. Use a staging tree for conflicts.

| File | Required output |
|---|---|
| RESEARCH.md | Executive verdict, evidence ledger, prior research summary, decisions, uncertainties and beta hypotheses. |
| PRD.md | Users, core tasks, scope by release, measurable acceptance criteria, non-goals and open product decisions. |
| SRD.md | Numbered functional and nonfunctional requirements, invariants, failure handling, privacy, offline and accessibility requirements. |
| TECH_STACK.md | Flutter/Dart selection and superseded Expo rationale, compatibility table, candidate versus verified versions, licenses and device proof gates. |
| ARCHITECTURE.md | Module ownership, dependency direction, write and read sequences, backups, error recovery and Mermaid diagrams. |
| DATABASE.md | ER diagram, columns, keys, indexes, constraints, atomic operations, migrations, fixtures, archive and restore policy. |
| FINANCIAL_LOGIC.md | Authoritative definitions, integer rounding, single and split posting, transfers, credit repayments, refund limits, cycles, reminders, allowance and worked examples. |
| DESIGN_SYSTEM.md | Supplied token mapping, light/dark decisions, semantic colors, text scaling, spacing, motion, navigation geometry and chart accessibility. |
| SCREEN_SPECIFICATIONS.md | Route and action matrix, all seven screens plus missing flows, loading/error/empty states, split editing and navigation behaviour. |
| IMPLEMENTATION_GUIDE.md | Ordered Astra tickets, dependencies, file ownership, migration safeguards, acceptance tests, validation commands and rollback conditions. No coding in this phase. |
| TESTING.md | Requirement-linked domain, database, widget, golden, integration, accessibility, privacy and recovery tests with expected amounts. |
| AGENTS.md | Concise Astra instructions, source precedence, change boundaries, no sensitive logs, verify before completion and update progress. |
| PROGRESS.md | Actual research status, unresolved decisions and ticket checklist. Mark implementation and runtime tests pending unless proven. |

Use stable IDs connecting PRD → SRD → financial rules → screens → tickets → tests. Put canonical formulas in FINANCIAL_LOGIC.md and link elsewhere. Include small Mermaid diagrams only where they clarify data relationships or sequence. Label user decisions, observed facts, proposals and unresolved assumptions separately.

## Coordinator acceptance gate

Check all 13 files exist and contain substantive content. Validate relative links, source evidence, requirement coverage and example arithmetic. Confirm a single Flutter runtime, fl_chart, no unintended Expo dependencies, one payment per receipt, no phantom income from transfers, and no recovery promises without tests. Return contradictions to the same final author for repair. Report thread statuses, document paths, evidence gaps and pending decisions. Stop before implementation.
