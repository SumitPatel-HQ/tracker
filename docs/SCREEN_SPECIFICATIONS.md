# SCREEN_SPECIFICATIONS.md — Routes, Screens & Flow Contracts (Revised V1.0)

- **Date:** 2026-12-31
- **V1.0 Screen Count:** **11 Active Screens** (`SCR-001`–`SCR-007`, `SCR-009`–`SCR-012`). **`SCR-008` (Linked Refund) is deferred to V1.5 (`F-009`).**
- **Supplied PNG references on disk (`deisgn_insop/`):** `dashboard.png`, `history.png`, `screen.png` (Budget), `quick add.png`, `aetting.png` (Settings), `insight.png`, `DESIGN.md`.

---

## 1. Route & Navigation Visibility Matrix

| Screen ID | Route | Name | V1.0 Status | Floating Capsule + `+`? | Features | Requirements |
|---|---|---|---|---|---|---|
| `SCR-001` | `/onboarding` | First-Run Setup | **V1.0** | **No** | `F-001` | `FR-001` |
| `SCR-002` | `/home` | Dashboard (Home) | **V1.0** | **Yes** | `F-006`, `F-012` | `FR-006`, `FR-019` |
| `SCR-003` | `/quick-add` (sheet) | Quick Add | **V1.0** | **No** | `F-007` | `FR-007`–`FR-009` |
| `SCR-004` | `/quick-add/split` | Split Receipt Editor | **V1.0 (Mandatory)** | **No** | `F-008` | `FR-010`, `FR-011` |
| `SCR-005` | `/budget` | Budget | **V1.0** | **Yes** | `F-013`, `F-014` | `FR-020`–`FR-022` |
| `SCR-006` | `/insights` | Insights (`fl_chart`) | **V1.0** | **Yes** | `F-016`, `F-017` | `FR-024`, `FR-025` |
| `SCR-007` | `/history` | History & Search | **V1.0** | **Yes** | `F-011` | `FR-016`–`FR-018` |
| `SCR-008` | `/history/:id/refund` | Linked Refund | **Deferred → V1.5** | No | `F-009` | `FR-012`–`FR-014` |
| `SCR-009` | `/settings` | Settings | **V1.0** | **No** | `F-018`, `F-020`, **`F-029`** | `FR-026`, `FR-027`, `FR-031` |
| `SCR-010` | `/tools` | Profile / Local Tools | **V1.0** | **No** | `F-004`, `F-005` | `FR-004`, `FR-005` |
| `SCR-011` | `/data` | Backup & Restore | **V1.0** | **No** | `F-019` | `FR-028` |
| `SCR-012` | `/lock` (guard) | Biometric / PIN Curtain | **V1.0** | **No** | `F-018` | `FR-026` |

---

## 2. Screen-by-Screen Specifications (V1.0 Active)

### `SCR-001` · Onboarding (First-Run Setup)
- **Steps:** (1) Local-only privacy summary (no account/cloud), (2) Currency (`INR ₹` default) + cycle anchor day (`1–31`), (3) First account (`Bank` or `Cash`) + optional opening balance.
- **Validation:** Anchor `1–31`; opening balance parsed as integer paise (`opening` event, excluded from Income/Spend).
- **Offline:** Works 100% offline.

### `SCR-002` · Dashboard (Home)
- **Layout:** Single-line app header (`Mindful Spend`) + hide-amounts eye toggle + Avatar (`→ SCR-010`). *(Bell icon hidden in V1.0 unless `OD-06` assigns a local view.)* Hero card: **Today's / Cycle Spend**, **Remaining Monthly Budget** (`spent / limit` label), **Total Owned Balance** (sum of all posted accounts, **including non-zero balances of archived accounts** so archiving never hides real money). **Recent Activity** (top 5 events) directly below.
- **Simplified:** Daily allowance and unpaid bills strip are **deferred to V1.5 (`F-015`)**.
- **Integrity:** Uses exact same Drift query as `SCR-005` for active cycle.
- **Empty state:** *"No spending logged yet — tap + to add your first purchase."*

### `SCR-003` · Quick Add (Single Expandable Sheet)
- **Top:** Mode toggle (`Expense` | `Income` | `Transfer`). Closing with dirty draft shows discard confirm.
- **Primary controls:** Aligned `₹` + large numeric amount display, default Account chip (`→` picker sheet preserving draft), 2×3 Recent Categories grid (flat in V1.0) + `Split` chip (`→ SCR-004`). For `Transfer`: `From` & `To` account chips (`From != To`), categories hidden.
- **Expandable `More`:** Merchant/title, date (default today local), note, payment method. *(Tags & repeat schedules deferred to V1.5.)*
- **Bottom:** Inline custom numeric keypad (or system IME) + **fixed progressive CTA above keyboard** (`Enter amount` → `Select category` → `Save`). Disabled while `isSaving == true`.

### `SCR-004` · Split Receipt Editor (Mandatory V1.0 — Spec-Driven)
- **Header:** Total payment amount (read-only banner) + live status pill: `₹X.XX remaining` (amber `#7e5700`), `₹X.XX over` (red `#ba1a1a`), or `Balanced ✓` (sage `#4d6450`).
- **Rows:** Editable category + integer minor-unit amount + optional memo + remove button (when `> 2` rows).
- **Actions:** `Add category`, `Assign remainder` (fills selected empty/active row), `Split evenly` (`RULE-003`: `[3334, 3333, 3333]` for `₹100/3`). *(No proportional split in V1.0 — deferred to V1.5 `F-021`.)*
- **Footer:** `Save split` disabled until `diff == 0` **AND every split row has `amount_minor > 0`** (rejects zero-paisa rows from `T < n` even splits, e.g., `[1,1,0]`, or prompts *"Remove ₹0.00 rows"*). Back returns draft to `SCR-003`; destructive discard asks confirm.

### `SCR-005` · Budget
- **Top:** Cycle period picker chip (single line) + `Create / Edit Budget` action.
- **Hero:** Remaining amount, `spent of limit`, half-up `%` used, `12dp` bar with status band (`On Track` / `Nearing Limit` / `Over Budget`).
- **Category Caps:** Independent cards showing category icon, `spent / cap`, status band (default `T = 80%`), and `Uncategorized` bucket if non-zero.
- **Simplified:** Rollover (`F-023`) and daily allowance/unpaid bills (`F-015`) deferred to V1.5.

### `SCR-006` · Insights (`fl_chart`)
- **Top:** Unified period selector (`This Cycle` | `Last Cycle` | `Last 7d`, scrollable if needed at `320dp`) + account scope filter.
- **Trend Card (`LineChart`):** Daily spending, headline total, straight-segment fallback, clamped tooltip, `Semantics` summary, tap point → filtered `SCR-007`.
- **Category Card (`PieChart`):** Positive slices (`Other` grouping), measured center overlay (`Total spend`), accessible list rows (`>= 48dp`), tap slice/row → filtered `SCR-007`. *(Negative `Credits` row activates with V1.5 `F-009`.)*
- **Zero data:** Calm empty message — **never** draw a fake placeholder ring.

### `SCR-007` · History & Search
- **Top:** Search field (title, merchant, category, note) + horizontally scrollable accessible filter chips (`Time Period`, `Category`, `Account`, `Type`) + `All filters`.
- **List:** Grouped by `effective_local_date` with daily spending header. Adaptive row height (no collisions at `2.0x` font scale). Right-aligned tabular INR amount. Split rows expand to show lines; category-filtered rows display **matched allocation** + *"of ₹X receipt"* badge.
- **Row actions:** Edit (including Split editing → `SCR-004`), Delete/Void (atomic + Undo snackbar). *(Linked Refund action deferred to V1.5 `F-009` / `SCR-008`.)*

### `SCR-009` · Settings
- **Groups:** *Appearance* (**Theme mode: System / Light / Dark** per `F-029`, compact density toggle), *Preferences* (default currency read-only info, cycle anchor day, hide amounts default), *Security & Privacy* (Biometric/PIN lock, timeout, provisional `FLAG_SECURE` toggle pending `OD-05`), *Data* (`→ SCR-011`), *About* (version, local-only statement, open-source licenses), *Reset Ledger* (danger zone with multi-step confirm).
- **Deferred:** Reminders / notification settings and threshold customization deferred to V1.5.
- **Switch styling:** M3 Sage (`#4d6450` track, `#ffffff` thumb on light) — **no blue switches**.

### `SCR-010` · Profile / Local Tools (Simplified — Spec-Driven)
- Opened via Avatar. **V1.0 tools:** Accounts (`create/edit/archive` cash & bank), Categories (`create/edit/reorder/archive`), Backup & Restore (`→ SCR-011`), Settings (`→ SCR-009`), Quick Tips.
- **Deferred / Hidden:** Scheduled bills (`F-015`), tags (`F-005`), Pro badges, connected banks, cloud sync, sign-out.

### `SCR-011` · Backup & Restore (Spec-Driven)
- **Encrypted Backup:** Passphrase + confirm (strength hint, warn that forgotten passphrase cannot be recovered) → create versioned encrypted archive → share/save via SAF (`share_plus`). Shows `last_backup_at_utc`.
- **Encrypted Restore:** Pick file (`file_picker`) → enter passphrase → decrypt directly into encrypted `.staging.sqlite` → validate → **Preview screen** (date range, event count, accounts, total owned balance) → confirm replace → atomic swap with `.rollback.sqlite` retained until next clean open (`T09`).
- **CSV Export:** Pending `OD-12` (optional lightweight read-only export or deferred to V1.5).

### `SCR-012` · App Lock Curtain & Auth Fallback (Spec-Driven)
- **Trigger:** Cold launch and resume when elapsed background time `>= lock_timeout_sec` (when lock enabled). Opaque surface blocking all underlying views — zero flash of amounts.
- **Layout:** App icon + `"Mindful Spend is locked"` + primary **`Unlock`** CTA (`biometricOnly: false`).
- **Fallbacks:** Biometric cancel/lockout falls back to device PIN/pattern/password; no-lock device continues safely with privacy warning; DB open/DEK error opens recovery screen (*Retry* or *Restore → `SCR-011`*).

---

## 3. Deferred Screen (V1.5)

- **`SCR-008` · Linked Refund (`/history/:id/refund`):** Deferred with `F-009` (Advanced Linked & Partial Refunds).

---

## 4. Global Layout, Loading & Error Rules

- **Loading:** Tonal skeleton placeholders — never flash `₹0.00` while projections load.
- **320dp & Safe Area:** `SafeArea` + `MediaQuery.viewInsets.bottom` so `Save` stays pinned above IME. Compact margins (`16dp`) when `width < 360dp` or `textScale >= 1.3x`. Long merchant names wrap (`maxLines: 2, ellipsis`).
