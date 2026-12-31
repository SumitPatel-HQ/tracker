# 11 · Design System Tokens, Typography, Accessibility & Padding

Status: ready-for-agent

## Parent
[Mindful Spend Settings](../spec.md) (Follow-up from `/code-review` of `136c2fe..ded60a5`)

## Objective
Bring the Settings module UI and shared chrome into strict compliance with `docs/DESIGN_SYSTEM.md` §5–§6 and accessibility guidelines (screen-reader labels, tabular figures, consistent row padding, and `320dp` / `2.0x` text-scale resilience).

## Scope (file ownership)
- `lib/theme/sage.dart`
- `lib/features/common.dart`
- `lib/features/activity.dart`
- `lib/features/category_management.dart`
- `lib/features/account_management.dart`
- `lib/features/number_format_settings.dart`
- Tests covering changed behavior (`test/widgets/appearance_settings_test.dart`, `test/widgets/number_format_test.dart`, `test/widgets/profile_accounts_test.dart`, or a focused new test if cleaner)

*Do not edit `lib/features/settings.dart`, `lib/features/general_settings.dart`, `lib/features/transaction_list_settings.dart`, `lib/features/calendar_format_settings.dart`, `lib/features/transaction_entry_settings.dart`, `lib/features/format.dart`, `lib/features/data_backup.dart`, or `MainActivity.kt` — those are owned by sibling tickets 12 and 13.*

## Tasks
1. **Typography scale (`DESIGN_SYSTEM.md` §5):** Map `titleMedium` and `bodySmall` in `spendTheme` (`lib/theme/sage.dart:51-62`) to the bundled Manrope / Hanken Grotesk scale so `profile_settings.dart:102`, `number_format_settings.dart:120`, and `activity.dart:69-80` stop falling back to M3 default styles.
2. **Card radius alignment (`DESIGN_SYSTEM.md` §6 `cardRadius = 20.0 dp`):** Align `Panel` (`lib/theme/sage.dart:152`, currently `24dp`), `SheetFrame` (`lib/features/common.dart:335`, currently `24dp`), and `Activity` (`lib/features/activity.dart:47`, currently `18dp`) to use `20dp` (or a shared token/constant).
3. **Accessible category icon labels:** In `CategoryManagement._edit` (`lib/features/category_management.dart:73`), replace raw icon key `tooltip: e.key` (e.g. `shopping_basket`, `receipt_long`) with human-readable labels.
4. **Tabular figures on transaction amounts:** Apply `FontFeature.tabularFigures()` to row amounts in `Activity` (`lib/features/activity.dart:38-44`) to match `NumberFormatSettings`.
5. **Consistent row padding inside `Panel`:** Add `contentPadding: EdgeInsets.zero` on `SwitchListTile` in `AccountManagement` (`lib/features/account_management.dart:68, 80`) and `CategoryManagement` (`lib/features/category_management.dart:88`).
6. **`320dp` / `2.0x` large-amount layout:** Make `NumberFormatSettings.previewRow` (`lib/features/number_format_settings.dart:30-42`) resilient for large INR amounts (`₹98,76,54,321.09`) at `320dp` / `2.0x` text scale without tight wrapping or overflow.

## Acceptance criteria
- `spendTheme` explicitly maps `titleMedium` and `bodySmall` with bundled fonts.
- `Panel`, `SheetFrame`, and `Activity` card/row container radii align with `20dp`.
- Screen-reader tooltips on category icon choices read human-friendly English labels (no underscores/raw keys).
- `Activity` amounts use `FontFeature.tabularFigures()`.
- `SwitchListTile` rows in `AccountManagement` and `CategoryManagement` use `contentPadding: EdgeInsets.zero`.
- `NumberFormatSettings` preview rows render cleanly at `320×640 @ 2.0x` text scale with no overflow.
- `flutter analyze --no-pub` passes with zero issues.
- Full relevant widget tests pass.

## Dependencies / Blocked by
- None (independent of tickets 12 and 13).
