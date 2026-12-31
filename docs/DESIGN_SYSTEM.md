# DESIGN_SYSTEM.md — Mindful Spend Visual & Interaction Tokens

- **Date:** 2026-12-31 (Updated for V1.0 Light + Dark Themes)
- **Source of truth:** `deisgn_insop/DESIGN.md` **YAML frontmatter hex ramp** (reconciled in [`audit/05-screens.md`](audit/05-screens.md) & [`audit/07-reconciliation.md`](audit/07-reconciliation.md) `C03`–`C06`, `C15`–`C16`).

---

## 1. Canonical Light-Theme Color Tokens

> [!CAUTION]
> **Hard accessibility bans:** NEVER use `#ffc255` (`secondary-container`) or `#D9A036` (prose amber) as **text on light surfaces** (`1.53:1` / `2.22:1` WCAG failure). NEVER use white text on `#8fa891` (`2.57:1`). Reject the stock blue toggle checkmarks observed in `aetting.png`.

| Token | Hex | Role & Allowed Usage |
|---|---|---|
| `surface` / `background` | `#f4fcf0` | Main pale mint canvas |
| `surfaceContainerLowest` | `#ffffff` | Primary elevated cards & sheets |
| `surfaceContainerLow` | `#eef6eb` | Subtle tonal wells & inactive inputs |
| `surfaceContainer` | `#e9f0e5` | Nav capsule fill / chips |
| `onSurface` | `#161d17` | Primary text, hero INR figures, icons on `#ffc255` / `#8fa891` |
| `onSurfaceVariant` | `#434842` | Metadata, dates, subtitles, secondary labels |
| `primary` | `#4d6450` | Active icons, links, primary buttons, M3 switch active track |
| `onPrimary` | `#ffffff` | Text/icons on `#4d6450` |
| `primaryContainer` | `#8fa891` | Soft sage fills **only with `#161d17` dark ink** |
| `secondary` | `#7e5700` | Accessible amber **text/icons on light surfaces** |
| `secondaryContainer` | `#ffc255` | Detached `+` FAB fill, highlight accents, chart focus dots |
| `onSecondaryContainer` | `#734f00` | Bold amber icon/label accent on `#ffc255` (prefer `#161d17` for `+`) |
| `error` | `#ba1a1a` | Over-budget text/icon/bar |
| `errorContainer` | `#ffdad6` | Over-budget / destructive banner background |
| `onErrorContainer` | `#93000a` | Text/icons inside `errorContainer` |

---

## 2. WCAG 2.1 Contrast Verification Table (Light Theme)

| Foreground / Background Pair | Ratio | AA Normal (4.5:1) | AA Large / UI (3.0:1) | Rule |
|---|---:|---|---|---|
| `#161d17` on `#f4fcf0` | **16.39:1** | Pass | Pass | Safe everywhere |
| `#434842` on `#f4fcf0` | **8.92:1** | Pass | Pass | Safe for metadata |
| `#4d6450` on `#f4fcf0` | **6.15:1** | Pass | Pass | Safe for active text/links |
| `#ffffff` on `#4d6450` | **6.45:1** | Pass | Pass | Safe for primary CTAs & M3 switches |
| `#161d17` on `#8fa891` | **6.69:1** | Pass | Pass | Safe for selected category tiles |
| `#7e5700` on `#f4fcf0` | **6.16:1** | Pass | Pass | **Required** for amber text on light canvas |
| `#161d17` on `#ffc255` | **10.72:1** | Pass | Pass | **Required** for `+` FAB icon |
| `#734f00` on `#ffc255` | **4.60:1** | Pass | Pass | Borderline; bold/icon only |
| `#ba1a1a` on `#f4fcf0` | **6.16:1** | Pass | Pass | Safe for alert text/icons |
| `#93000a` on `#ffdad6` | **7.24:1** | Pass | Pass | Safe for error banners |
| `#ffc255` on `#f4fcf0` | **1.53:1** | **FAIL** | **FAIL** | **BANNED** as text/thin line |
| `#D9A036` on `#f4fcf0` | **2.22:1** | **FAIL** | **FAIL** | **BANNED** as text |
| `#ffffff` on `#8fa891` | **2.57:1** | **FAIL** | **FAIL** | **BANNED** |

---

## 3. Dark Theme — NOW IN V1.0 (`F-029`, Token Sign-Off Pending `OD-02`)

**Promoted to V1.0 Core MVP (2026-12-31).** `deisgn_insop/DESIGN.md` has zero dark-mode tokens and zero dark-mode mockups exist, so the **candidate tonal ramp below requires Sumit's preview approval (`OD-02`) before `TKT-004` / `F-029` locks hex values**:

| Token (Candidate) | Hex | Role |
|---|---|---|
| `surface` / `background` | `#141914` | Deep forest-neutral canvas |
| `surfaceContainerLow` | `#1D241E` | Subtle tonal wells & inactive inputs |
| `surfaceContainer` | `#242B24` | Primary elevated cards & nav capsule |
| `surfaceContainerHigh` | `#2E372F` | Modal sheets & pressed states |
| `primary` / `primaryContainer` | `#8fa891` | Soft sage accents (`5.66:1` on `#242B24`) |
| `secondary` / `secondaryContainer` | `#ffc255` | Detached `+` FAB & highlight accent (`9.06:1` on `#242B24`) |
| `onSurface` | `#E4EBE4` | Primary text (verify exact ratio in `TST-007`) |
| `onSurfaceVariant` | `#B2BDB3` | Metadata & secondary labels (verify exact ratio in `TST-007`) |
| `error` | `#FFB4AB` | Over-budget alert text/icon on dark surfaces |

*(All dark-mode token pairs must pass automated WCAG AA contrast checks in `TST-007`: `>= 4.5:1` text, `>= 3.0:1` UI.)*

---

## 4. Semantic Budget Status Bands (`T = 80%` Default, `OD-03`)

Every budget card combines **color + icon + text label** (never color alone) with **half-up integer `%`** ([`FINANCIAL_LOGIC.md`](FINANCIAL_LOGIC.md) `RULE-009`):

| Band | Condition | Light Fill / Text | Label |
|---|---|---|---|
| **On Track** | `pct < T` | `primary` (`#4d6450`) / `#4d6450` | `On Track` |
| **Nearing Limit** | `T <= pct <= 99%` | `secondaryContainer` (`#ffc255`) / `#7e5700` | `Nearing Limit` |
| **Over Budget** | `pct >= 100%` | `error` (`#ba1a1a`) / `#ba1a1a` | `Over Budget` |

- Progress bar height: **`12dp`** rounded ends. Visually clamp fill to `[0.0, 1.0]` while printing true overage in text (e.g., `112% used · ₹960 over`).

---

## 5. Typography (Bundled Offline — Zero CDN Fetch)

Bundle both **`Manrope`** and **`Hanken Grotesk`** font files in `assets/fonts/` (verify OFL licenses). Scale with Android system `textScaler` up to **`2.0x`**; never clip inside fixed-height boxes.

| Role | Font Family | Size / Line Height (sp) | Weight | Usage |
|---|---|---:|---:|---|
| `displayLarge` | Manrope | `48 / 56` | `800` | Quick Add amount (scales down gracefully if >10 chars) |
| `displayMedium` | Manrope | `36 / 44` | `700` | Dashboard hero amount |
| `headlineSmall` | Manrope | `24 / 32` (`20 / 28` compact) | `600` | Screen titles |
| `bodyLarge` | Manrope | `18 / 28` | `500` | Card hero values, primary rows |
| `bodyMedium` | Manrope | `16 / 24` | `400` | Merchants, descriptions, inputs |
| `labelMedium` | Hanken Grotesk | `14 / 20` | `600` | Buttons, chips, nav labels |
| `labelSmall` | Hanken Grotesk | `12 / 16` | `500` | Timestamps, axis ticks, helper text |

---

## 6. Spacing, Radius & Motion

- **Base grid:** `8dp` (`xs=4`, `sm=8`, `md=16`, `lg=24`, `xl=32`).
- **Card radius:** **`cardRadius = 20.0 dp`**.
- **Responsive horizontal margin & card padding:**
  - Standard (`width >= 360dp` and `textScale < 1.3x`): **`24dp`** outer margin / **`20–24dp`** card padding.
  - Compact (`width < 360dp` or `textScale >= 1.3x`): **`16dp`** outer margin / **`16dp`** card padding.
- **Shadows:** Subtle soft elevation (`elevation: 1–2`) + tonal surface contrast.
- **Motion:** Calm `180–240ms` ease-out transitions. Honor `MediaQuery.disableAnimations` by collapsing durations to `0ms`.

---

## 7. One UI Floating Capsule + Detached `+` Geometry

Shown on the **4 top-level tabs only** (`Home`, `Budget`, `Insights`, `History`). Hidden on Quick Add, Split Editor, Settings, Profile/Tools, Onboarding, Backup, and Lock Curtain.

```text
|<--16-->|[  Home  |  Budget  | Insights | History  ]|<-12->|[  +  ]|<--16-->|
          <-------------- 212dp at 320dp ------------->       64dp
          height: 64dp (pill radius 32dp)                     64×64 rounded-sq (r=20dp)
```

- At **`320dp` width:** `320 - 16 - 16 - 12 - 64 = 212dp` → **`53dp` per tab** (exceeds Android `48dp` minimum touch target).
- **Scroll bottom padding on tab bodies:** `64 + max(viewPadding.bottom, 12) + 24 >= 100dp` so last rows are never covered.
- `+` button: `#ffc255` fill, `#161d17` icon (`10.72:1` contrast), `Semantics(button: true, label: 'Add transaction')`.
- Nav tabs: Animated pill indicator, clear active icon, `Semantics(selected: isActive)`.

---

## 8. Chart Styling & Accessibility (`fl_chart 1.3.2`)

- **LineChart stroke (`OD-01` pending):** Proposed Option A — **Sage `#4d6450` stroke** (light) / **`#8fa891`** (dark) (`2.5–3dp`) + soft translucent fill + **Amber `#ffc255` peak/selected dot**.
- **Curve safety:** `preventCurveOverShooting: true`, `curveSmoothness: 0.25`, **plus straight-segment fallback (`isCurved: false`)** on sharp spikes.
- **PieChart:** Positive slices only (`showTitle: false`), `Other` grouping, center overlay via `LayoutBuilder` + `FittedBox(fit: BoxFit.scaleDown)`, and **full accessible list equivalent** (`>= 48dp` rows) with explicit Flutter `Semantics`. *(Negative `Credits` row activates with V1.5 `F-009`.)*
