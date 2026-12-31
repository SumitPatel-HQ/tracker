# 12 · Settings Spec Bugs, Duplication & Cleanup

Status: ready-for-agent

## Parent
[Mindful Spend Settings](../spec.md) (Follow-up from `/code-review` of `136c2fe..ded60a5`)

## Objective
Fix the spec bugs, duplicated preference-save wrappers, out-of-scope duplicate `Reset ledger` action, and convoluted `BigInt` branch identified during `/code-review`.

## Scope (file ownership)
- `lib/features/transaction_list_settings.dart`
- `lib/features/calendar_format_settings.dart`
- `lib/features/transaction_entry_settings.dart`
- `lib/features/general_settings.dart`
- `lib/features/settings.dart`
- `lib/features/format.dart`
- Tests covering changed behavior (`test/calendar_format_test.dart`, `test/widgets/calendar_format_test.dart`, `test/widgets/transaction_list_layout_test.dart`, `test/widgets/settings_test.dart`, `test/format_test.dart`)

*Do not edit `lib/theme/sage.dart`, `lib/features/common.dart`, `lib/features/activity.dart`, `lib/features/category_management.dart`, `lib/features/account_management.dart`, `lib/features/number_format_settings.dart`, `lib/features/data_backup.dart`, or `MainActivity.kt` — those are owned by sibling tickets 11 and 13.*

## Tasks
1. **Preview ignores user format prefs (S06/S10/S11):** In `TransactionListSettings._previewSession()` (`lib/features/transaction_list_settings.dart:99-105`), attach a copy of `_previewLedger` with `prefs: s.book!.prefs` (or pass prefs through) so `Activity(previewSession, ...)` and `previewSession.show(...)` respect both the chosen S10 date format and S11 international grouping / precision.
2. **Default first weekday mismatch (S10):** In `CalendarFormatPreferences` (`lib/features/calendar_format_settings.dart:49-50` vs `:122`), `defaultWeekday` currently uses `DateTime.monday` for app grids while `pickerBuilder` sets `firstDayOfWeekIndex = 0` (Sunday). Align them consistently (both Monday = `DateTime.monday` / index `1`, or document/test the single chosen default so grids and pickers match).
3. **Unawaited lock-timeout save (S03):** In `GeneralSettings` (`lib/features/general_settings.dart:91-100`), `await` `saveSetting(...)` inside `pick<AppLockDelay>` and guard against concurrent saves, matching `anchorPicker`.
4. **Remove out-of-scope duplicate `Reset ledger` (S03):** Remove the **Reset ledger** button/flow from `GeneralSettings` (`lib/features/general_settings.dart:102-132`), since S03 explicitly marks reset out of scope and `DataPage` (`lib/features/data_backup.dart`) already owns it with error handling.
5. **Deduplicate `saveSetting` wrapper:** Reuse `saveSetting` from `lib/features/settings.dart:96-105` in `transaction_list_settings.dart` (remove `_saveLayoutSetting`), `calendar_format_settings.dart`, and `transaction_entry_settings.dart`.
6. **Consistent row padding inside `Panel`:** Add `contentPadding: EdgeInsets.zero` on `SwitchListTile` in `GeneralSettings` (`lib/features/general_settings.dart:68, 74`) and `AppearanceSettings` (`lib/features/settings.dart:123`).
7. **Simplify `BigInt` branch:** Clean up `format.dart:85-90` so it converts directly to `BigInt` without mixing `int` and `BigInt` in a ternary + type check.

## Acceptance criteria
- `TransactionListSettings` preview row and daily total honor both S10 date format (`iso` vs `short`) and S11 number grouping (`international` vs `indian`).
- `CalendarFormatPreferences` app grid and `showDatePicker` / `showDateRangePicker` use the same first weekday under `default`.
- Changing `Lock after` timeout awaits persistence and guards concurrent saves.
- `GeneralSettings` no longer shows `Reset ledger` (still available in Data & Backup).
- No duplicate `saveSetting` / `_saveLayoutSetting` wrappers remain in the four settings files.
- `SwitchListTile` rows in `GeneralSettings` and `AppearanceSettings` use `contentPadding: EdgeInsets.zero`.
- `format.dart` percent ratio calculation is simplified with identical math/test results.
- `flutter analyze --no-pub` passes with zero issues.
- Full relevant unit and widget tests pass.

## Dependencies / Blocked by
- None (independent of tickets 11 and 13).
