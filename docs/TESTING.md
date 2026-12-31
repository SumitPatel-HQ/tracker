# TESTING.md — Requirement-Linked Verification Plan (Revised V1.0)

> [!WARNING]
> **Execution status: ALL tests below are `PLANNED / UNEXECUTED`.**
> Zero application code exists yet. Arithmetic for `T01`–`T04`, `T06`, and `E01`–`E11` was **paper-verified only** in [`audit/07-reconciliation.md`](audit/07-reconciliation.md). Never report a test as passed until executed in Flutter/Dart CI or on a physical device.

---

## 1. V1.0 Core Regression Suite

*(Tests exclusively required by deferred V1.5 features — `T05` refund cap, `T07` daily allowance/bills, `E03`–`E05` & `E10` linked refunds — are preserved in §5 so IDs never break.)*

| Test ID | Links | Layer | Exact Input (INR Paise) | Expected Assertion | Status |
|---|---|---|---|---|---|
| `T01` | `F-003`, `F-008`, `RULE-002` | Domain + DB | Open Bank `1000000`, Limit `800000`. Purchase `245000` (`[160000, 65000, 20000]`). | Bank `755000`, Events `1` (+ opening), Spend `245000`, Rem `555000`, Groceries `160000`, Household `65000`, Personal `20000`, Income `0`. | **Planned** |
| `T02` | `F-007`, `F-008`, `FR-009`, `FR-011` | Domain + DB | Target `245000`. Try `[160000, 65000, 19999]` (`+1`), `[160000, 65000, 20001]` (`-1`), rapid double tap same `idempotency_key`, forced throw before commit. | Mismatches rejected (0 rows). Double tap commits once (`1` Event, `1` Posting, `3` Allocs). Throw rolls back completely. | **Planned** |
| `T03` | `F-008`, `RULE-003` | Domain + DB | Even split `10000` across `3` rows. Save & reopen. | Exactly `[3334, 3333, 3333]`, sum `10000`. Identical order after reload. | **Planned** |
| `T04` | `F-010`, `RULE-005` | Domain + DB | Transfer `50000` Bank→Cash. | Net owned balance delta `0`, Spend `0`, Income `0`. Single-leg delete rejected. | **Planned** |
| `T06` | `F-013`, `RULE-008` | Domain | Anchor `31` in leap year `2024` and non-leap `2025`. | 2024: `[Jan 31, Feb 29)` → `[Feb 29, Mar 31)` → `[Mar 31, Apr 30)` → `[Apr 30, May 31)`. 2025: `[Jan 31, Feb 28)` → `[Feb 28, Mar 31)`. | **Planned** |
| `T08` | `F-016`, `F-017`, `RULE-012` | Domain + Widget | Empty, flat (`50000`/d), large (`1234567890`). | No `NaN`/div-by-zero; flat spans cleanly; large tooltip stays inside card; pie sum equals total spend. | **Planned** |
| `T09` | `F-019`, `FR-028`, `NFR-004` | Integration (A16) | (a) Restore after reinstall with fresh device DEK, (b) wrong passphrase, (c) truncated/corrupt file, (d) simulated kills at `validating`, all 4 rename states of `swapping`, and `verifying` in `restore_state.json`. | Fresh-DEK restore readable & exact; all failures preserve **exact logical ledger equivalence** (row counts, IDs, postings, allocations, balances, cycle totals unchanged; physical file bytes may differ after WAL checkpoint). `.rollback.sqlite` retained until next clean open. | **Planned** |
| `T10` | `F-006`, `F-029`, `NFR-005`–`NFR-009` | Widget + Golden + A16 | `320dp` width, `2.0x` font scale, IME open, **light & dark themes**, gesture + 3-button nav, `₹1,23,45,678.90`, long merchant name. | Save reachable; `53dp/tab >= 48dp`; zero clipped labels or `RenderFlex` overflow; TalkBack labels present. | **Planned** |

---

## 2. V1.0 Adversarial Edge-Case Suite

| ID | Scenario | Expected Result | Status |
|---|---|---|---|
| `E01` | `±1` paisa mismatch (`244999` / `245001` vs `245000`) | Rejected in UI **and** DB tx; zero rows written. | **Planned** |
| `E02` | Rapid double tap / retry submit | UI guard + `UNIQUE(idempotency_key)` commits once. | **Planned** |
| `E06` | Midnight/DST boundary & anchor `31` | Event on `2024-02-29` enters Cycle 2 only (half-open `[start, end)`). | **Planned** |
| `E07` | Category caps vs total limit (`₹8,000` total + `₹3,000` + `₹2,000` caps) | Total remaining still computed against `₹8,000`, never `₹13,000`. | **Planned** |
| `E08` | Parent event vs child allocation sum | Balances sum `Posting` only (`events.status = 'posted'`); spending sums `Allocation` only. | **Planned** |
| `E09` | Void + Undo balance restoration | Voiding removes event from balances & reports; Undo restores exact prior state. | **Planned** |
| `E11` | Mismatched income posting vs allocation sum | Income posting `500000` with allocations `[499999]` rejected inside DB transaction (zero rows written). | **Planned** |
| `E12` | Rejected split edit preserves original rows | Editing balanced split `[160000, 65000, 20000]` to unbalanced `[160000, 65000, 19999]` or zero-row `[1, 1, 0]` rolls back completely; original rows intact. | **Planned** |
| `E13` | Atomic transfer edit updates both legs | Editing transfer `50000` → `75000` updates both postings (`-75000`, `+75000`) atomically; forced failure leaves both at `±50000`. | **Planned** |

---

## 3. V1.0 Chart Adapter Tests (`CH-01`–`CH-07`, `fl_chart 1.3.2`)

| ID | Chart | Scenario | Assertion | Status |
|---|---|---|---|---|
| `CH-01` | `LineChart` | Empty / all-zero elapsed days | Finite `minY=0 < maxY=100`; zero `NaN` crashes. | **Planned** |
| `CH-02` | `LineChart` | Flat positive series (`50000`/day) | Explicit `[0, 625]` (`+25%` headroom above flat value). | **Planned** |
| `CH-03` | `LineChart` | Volatile spike `[0,0,5000,0,0]` | Straight-segment fallback (`isCurved: false`) activates. | **Planned** |
| `CH-04` | `LineChart` | Large INR tooltip at `320dp` edge point | `fitInsideHorizontally/Vertically: true`; no clipping. | **Planned** |
| `CH-05` | `PieChart` | Positive category slices + `"Other"` grouping drill-down | Ring sums to `Spend(C)`; tapping `"Other"` drills down to matching grouped History categories. | **Planned** |
| `CH-06` | `PieChart` | Zero spending (empty cycle) | Empty ring state rendered; zero fake ring. | **Planned** |
| `CH-07` | Both | TalkBack / `2.0x` font scale + tap drill-down | Explicit `Semantics` summary + `>= 48dp` list rows; tap navigates to filtered History. | **Planned** |

---

## 4. Security, Privacy, Theme & Accessibility Tests (`TST-001`–`TST-005`, `TST-007`–`TST-008`)

| ID | Category | Test | Pass Condition | Status |
|---|---|---|---|---|
| `TST-001` | Encryption | Inspect raw `.sqlite` bytes on Galaxy A16 | First 16 bytes != `"SQLite format 3\0"`. | **Planned** |
| `TST-002` | Network | Inspect merged release `AndroidManifest.xml` | Zero `android.permission.INTERNET` entry. | **Planned** |
| `TST-003` | Logging | Run purchase/backup flow in release build | Zero amounts, merchants, notes, keys in `logcat`. | **Planned** |
| `TST-004` | Android Backup | Verify `allowBackup="false"` & extraction XML | DB/WAL/SHM/prefs excluded from cloud & D2D transfer. | **Planned** |
| `TST-005` | Lock & Recents | Background app with `FLAG_SECURE` + `local_auth` | Recent-app thumbnail blanked; PIN fallback works; no-lock device safe. | **Planned** |
| `TST-007` | Contrast Audit | Automated check of `lib/theme/` **light & dark** pairs | Zero text below **`4.5:1`**; zero UI components below **`3.0:1`**; no `#ffc255` text on `#f4fcf0`. | **Planned** |
| `TST-008` | Golden Suite | **Light & dark** goldens for `SCR-002`–`SCR-007` at `320dp` & `412dp` | Zero visual regressions, clipped peaks, or overlapping nav. | **Planned** |

---

## 5. Deferred V1.5 Tests (Preserved IDs — Do Not Execute in V1.0)

| ID | Deferred Feature | Summary |
|---|---|---|
| `T01-R` / `T05` / `E03` / `E04` / `E05` / `E10` | `F-009` Linked Refunds | Refund caps, shrink-below-refunded rejection, cross-cycle negative credits, concurrent refund serialization. |
| `T07` | `F-015` Daily Allowance & Bills | `max(0, remaining - unpaid) ~/ days` atomic bill reservation clearing. |
| `TST-006` | V1.5 Local Reminders | `POST_NOTIFICATIONS` denial & `NotificationVisibility.private` locked-screen text check. |
