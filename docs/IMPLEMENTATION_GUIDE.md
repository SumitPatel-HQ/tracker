# IMPLEMENTATION_GUIDE.md — Simplified V1.0 Ordered Astra Tickets

- **Date:** 2026-12-31
- **Status:** **Planning only — zero application code written.** Execute tickets sequentially by stage; respect dependencies and update [`PROGRESS.md`](../PROGRESS.md) after each ticket.
- **Future Implementation Team:**
  - **GPT Astra:** Primary frontend developer, design implementation, and final app integration (retains integration ownership).
  - **Helium (Antigravity):** Supporting agent for financial logic, database, architecture, and complex technical tasks.
  - **Muse Ember 1.1 Free (OpenCode):** Supporting agent for isolated components, utilities, testing, and code review.

---

## Stage 0 · Inventory, SDK & Security Proof (Blocks Real Data — `G-01`–`G-06`)

| Ticket | Title & Scope | Deps | Owned Paths | Suggested Owner | Acceptance / Tests |
|---|---|---|---|---|---|
| `TKT-001` | Workspace inventory sign-off (`OD-08`) & Flutter Android scaffold (`minSdk 24`, no `INTERNET` in `main` manifest) | — | `android/`, `pubspec.yaml`, `lib/main.dart` | Astra | Clean `flutter doctor` + empty app runs on Galaxy A16 |
| `TKT-002` | Resolve pruned V1.0 candidate packages ([`TECH_STACK.md`](TECH_STACK.md)) into `pubspec.lock`; audit licenses (`flutter pub deps`) | `TKT-001`, `OD-12` | `pubspec.yaml`, `pubspec.lock`, `NOTICE.md` | Astra | Gate `G-01`: zero EOL SQLite, zero Expo, zero notification deps |
| `TKT-003` | **`sqlite3mc` build hook + `flutter_secure_storage` DEK prototype** (three-part encryption proof on Galaxy A16) | `TKT-002` | `lib/data/db/`, `lib/platform/key_store.dart` | Helium | Gates `G-02`, `G-03`: encrypted header != plaintext, keyless fails, keyed reads exact fixture |
| `TKT-003b` | Synthetic-data lock & restore prototype on Galaxy A16 (`local_auth` fallback + `FLAG_SECURE` + encrypted staging restore/rollback + `Argon2id` benchmark) | `TKT-003` | `lib/platform/auth_gate.dart`, `lib/data/backup/` | Helium | Gates `G-04`, `G-05`: biometric/PIN fallback works; restore survives wrong pass/corrupt/kill |
| `TKT-003c` | Merged release manifest & backup exclusion audit (`allowBackup="false"`, `data_extraction_rules.xml`, zero `INTERNET`) | `TKT-003b` | `android/app/src/main/` | Astra / Muse | Gate `G-06`: release APK manifest omits `INTERNET` & excludes DB/WAL/SHM/prefs |
| `TKT-004` | Design token theme (`DESIGN_SYSTEM.md` **light + dark themes**, `F-029`) + bundled `Manrope` / `Hanken Grotesk` fonts | `TKT-001`, `OD-02` | `lib/theme/`, `assets/fonts/` | Astra | WCAG contrast unit test (`TST-007`) for both light & dark palettes |

---

## Stage 1 · Pure-Dart Ledger Engine & Simplified Encrypted Database

| Ticket | Title & Scope | Deps | Owned Paths | Suggested Owner | Acceptance / Tests |
|---|---|---|---|---|---|
| `TKT-005` | Pure-Dart models & V1.0 rules: minor-unit parser, split/even split, transfers, void/Undo, clamped cycles, category caps, chart projections (`RULE-001`–`005`, `007`–`009`, `011`–`012`) | `TKT-001` | `lib/domain/` | Helium | Zero Flutter/Drift imports; `dart test test/domain/` passes `T01`–`T04`, `T06` |
| `TKT-006` | Simplified Drift `v1` schema (10 tables per [`DATABASE.md`](DATABASE.md)), FKs, 5 indexes, `idempotency_key`, migration harness | `TKT-003`, `TKT-005`, `OD-11` | `lib/data/db/` | Helium | Migration test from empty & fixture DB; FK reject test; zero unused V1.5 tables |
| `TKT-007` | Atomic repository & use cases (opening, purchase, split, income, transfer, **correction**, void + Undo, account/category archive) | `TKT-006`, `OD-10` | `lib/application/`, `lib/data/repositories/` | Helium | Forced throw rolls back cleanly; double-tap posts once; event-kind invariants verified before `COMMIT` |
| `TKT-008` | Full V1.0 domain + Drift regression suite (`T01`–`T04`, `T06`, `E01`–`E02`, `E06`–`E09`, `E11`–`E13`) | `TKT-007` | `test/domain/`, `test/data/` | Muse Ember | 100% pass with exact integer-paise assertions |

---

## Stage 2 · Daily-Use UI Shell, Entry Flows, Budgets & Charts

| Ticket | Title & Scope | Deps | Owned Paths | Suggested Owner | Acceptance / Tests |
|---|---|---|---|---|---|
| `TKT-009` | Onboarding (`SCR-001`), Accounts/Categories management UI (`F-004`, `F-005` in `SCR-010`) + One UI floating capsule & detached `+` (`F-006`) + `go_router` shell | `TKT-004`, `TKT-007` | `lib/app/`, `lib/features/onboarding/`, `lib/features/settings/` | Astra | Create/edit/archive works; nav hidden on forms; `48dp+` targets at `320dp` |
| `TKT-010` | Quick Add sheet (`SCR-003`): Expense/Income/Transfer, keypad, account chip, recent categories, fixed Save | `TKT-009` | `lib/features/quick_add/` | Astra | Draft survives picker return; IME keeps Save reachable |
| `TKT-011` | **Mandatory Split Receipt Editor (`SCR-004`)**: manual allocation, live remaining, `Assign remainder`, `Split evenly`, split edit | `TKT-010` | `lib/features/quick_add/` | Astra + Helium review | Rejects `±₹0.01`; `[3334,3333,3333]` even split; atomic save |
| `TKT-012` | History (`SCR-007`): date grouping, search, basic filters, category-filtered badges, edit/split-edit, atomic void + Undo | `TKT-011` | `lib/features/history/` | Astra | Undo restores exact state; no wrapped collisions |
| `TKT-013` | Budget (`SCR-005`): clamped cycles, total limit, category caps, simple status bands (`On Track`/`Nearing Limit`/`Over Budget`, `T = 80%`) | `TKT-012` | `lib/features/budget/` | Astra | Half-up `%`; caps do not inflate total (`E07`) |
| `TKT-014` | Dashboard / Home (`SCR-002`): single-query hero (spend, budget remaining, owned balance), hide-amounts toggle, recent activity | `TKT-013` | `lib/features/dashboard/` | Astra | Matches Budget query exactly for same cycle/scope |
| `TKT-015` | Insights (`SCR-006`): `fl_chart` `LineChart` & `PieChart` adapters, semantics, accessible list, drill-down | `TKT-012`, `OD-01` | `lib/features/insights/` | Astra + Muse tests | `CH-01`–`CH-07` pass; tap opens filtered History |

---

## Stage 3 · Beta Hardening, Privacy, Backup Recovery & Accessibility

| Ticket | Title & Scope | Deps | Owned Paths | Suggested Owner | Acceptance / Tests |
|---|---|---|---|---|---|
| `TKT-016` | Production integration & retest of `local_auth` lock curtain (`SCR-012`), timeout, `FLAG_SECURE`, `allowBackup="false"` + XML rules | `TKT-003b`, `TKT-009` | `android/`, `lib/platform/auth_gate.dart` | Helium / Astra | Gate `G-04` retest on real app; no-PIN fallback safe; D2D excluded |
| `TKT-017` | Production integration & retest of versioned encrypted backup (`Argon2id` + `XChaCha20-Poly1305`), encrypted `.staging.sqlite` restore, `restore_state.json`, preview, rollback (`T09`) | `TKT-003b`, `TKT-007`, `TKT-016` | `lib/data/backup/`, `lib/features/settings/` | Helium / Astra | Gate `G-05` retest on real app (`T09` reinstall + kill phases) |
| `TKT-018` | Essential Settings (`SCR-009`, light/dark/system theme toggle, M3 sage switches) & Local Tools (`SCR-010`) polish | `TKT-004`, `TKT-013`, `TKT-016` | `lib/features/settings/` | Astra | Zero notification clutter; dark/light switch persists |
| `TKT-019` | Accessibility, `320dp` width, `2.0x` font scale, **light + dark** golden suite & TalkBack pass (`T10`) | `TKT-014`, `TKT-015`, `TKT-018` | `test/widgets/`, `test/goldens/` | Muse Ember | Zero overflow/clipping; all controls labeled |
| `TKT-020` | Release-manifest no-network retest (`G-06`), CI workflow (`analyze` + `test`), Galaxy A16 readiness check | `TKT-017`, `TKT-019` | `.github/workflows/`, `PROGRESS.md` | Astra / Muse | Release APK built; zero `INTERNET` permission |

---

## Standard Validation Commands

```pwsh
flutter analyze
dart test test/domain/
flutter test test/data/ test/widgets/
flutter test --update-goldens test/goldens/   # Only when visual change is intentional
flutter build apk --release
# Inspect merged release manifest for INTERNET permission (must be absent)
```

---

## Rollback Conditions

Halt release if any `T01`–`T04`, `T06`, `E01`–`E02`, `E06`–`E09`, `E11`–`E13` invariant fails, `sqlite3mc` raw file exposes plaintext SQLite header, any `T09` restore failure damages the live DB, release merged manifest includes `INTERNET`, or `RenderFlex` overflow blocks `Save` at `320dp` / `2.0x` font scale.
