import 'common.dart';

const calendarDateFormatKey = 'calendar_date_format';
const calendarDatePickerEntryModeKey = 'calendar_date_picker_entry_mode';
const calendarFirstWeekdayKey = 'calendar_first_weekday';

/// How ledger dates are presented. Storage always stays canonical ISO, so
/// this choice never changes a stored date, budget cycle, filter or export.
enum DateDisplayFormat {
  short('short'),
  iso('iso');

  const DateDisplayFormat(this.value);
  final String value;

  static DateDisplayFormat fromPref(String? raw) =>
      raw == iso.value ? iso : DateDisplayFormat.short;
}

/// Whether Flutter date pickers open on the calendar grid or on typed input.
enum DatePickerEntryChoice {
  calendar('calendar'),
  typed('typed');

  const DatePickerEntryChoice(this.value);
  final String value;

  DatePickerEntryMode get flutterEntryMode => switch (this) {
    DatePickerEntryChoice.calendar => DatePickerEntryMode.calendarOnly,
    DatePickerEntryChoice.typed => DatePickerEntryMode.inputOnly,
  };

  static DatePickerEntryChoice fromPref(String? raw) =>
      raw == typed.value ? typed : DatePickerEntryChoice.calendar;
}

/// First weekday for app calendar grids. `defaultWeekday` keeps the existing
/// Monday-first grid and the picker's English (US) week start.
enum CalendarFirstWeekday {
  defaultWeekday('default', 'Default'),
  monday('monday', 'Monday'),
  sunday('sunday', 'Sunday');

  const CalendarFirstWeekday(this.value, this.label);
  final String value;
  final String label;

  /// `DateTime weekday` constant for app-owned calendar grids.
  int get gridFirstWeekday =>
      this == CalendarFirstWeekday.sunday ? DateTime.sunday : DateTime.monday;

  /// Scoped picker locale. English is retained either way; the region only
  /// selects the picker's week start and the order typed input expects.
  Locale get pickerLocale => this == CalendarFirstWeekday.monday
      ? const Locale('en', 'GB')
      : const Locale('en', 'US');

  static CalendarFirstWeekday fromPref(String? raw) =>
      CalendarFirstWeekday.values
          .where((day) => day.value == raw)
          .firstOrNull ??
      CalendarFirstWeekday.defaultWeekday;
}

/// Shared date-presentation policy read from `app_preferences`.
class CalendarFormatPreferences {
  const CalendarFormatPreferences({
    this.dateFormat = DateDisplayFormat.short,
    this.pickerEntry = DatePickerEntryChoice.calendar,
    this.firstWeekday = CalendarFirstWeekday.defaultWeekday,
  });

  static const defaults = CalendarFormatPreferences();

  factory CalendarFormatPreferences.fromPrefs(Map<String, String> prefs) =>
      CalendarFormatPreferences(
        dateFormat: DateDisplayFormat.fromPref(prefs[calendarDateFormatKey]),
        pickerEntry: DatePickerEntryChoice.fromPref(
          prefs[calendarDatePickerEntryModeKey],
        ),
        firstWeekday: CalendarFirstWeekday.fromPref(
          prefs[calendarFirstWeekdayKey],
        ),
      );

  final DateDisplayFormat dateFormat;
  final DatePickerEntryChoice pickerEntry;
  final CalendarFirstWeekday firstWeekday;

  DatePickerEntryMode get flutterEntryMode => pickerEntry.flutterEntryMode;
  Locale get pickerLocale => firstWeekday.pickerLocale;
  int get gridFirstWeekday => firstWeekday.gridFirstWeekday;

  String dateLabel(DateTime date) => switch (dateFormat) {
    DateDisplayFormat.short => dayLabel(date),
    DateDisplayFormat.iso => isoDayLabel(date),
  };

  String monthLabel(int year, int month) => switch (dateFormat) {
    DateDisplayFormat.short => monthYearLabel(year, month),
    DateDisplayFormat.iso => '$year-${month.toString().padLeft(2, '0')}',
  };

  /// Short cycle label for chart axes and legends.
  String cycleLabel(Period period) {
    final wholeMonth = period.start.day == 1 && period.end.day == 1;
    return switch (dateFormat) {
      DateDisplayFormat.short =>
        wholeMonth
            ? monthAbbreviations[period.start.month - 1]
            : '${period.start.day} '
                  '${monthAbbreviations[period.start.month - 1]}',
      DateDisplayFormat.iso =>
        wholeMonth
            ? monthLabel(period.start.year, period.start.month)
            : dateLabel(period.start),
    };
  }

  /// Scoped picker localization override that retains English while applying
  /// [CalendarFirstWeekday] without requiring `flutter_localizations`.
  Widget pickerBuilder(BuildContext context, Widget? child) {
    final firstDayIndex = firstWeekday == CalendarFirstWeekday.monday ? 1 : 0;
    return Localizations.override(
      context: context,
      locale: pickerLocale,
      delegates: [_EnglishCalendarLocalizationsDelegate(firstDayIndex)],
      child: child,
    );
  }

  static const _weekdayNames = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// Seven weekday headers starting at [gridFirstWeekday], each with its
  /// one-letter display form and full accessible name.
  List<({String letter, String name})> get weekdayHeaders => [
    for (var i = 0; i < 7; i++)
      (
        letter: _weekdayNames[((gridFirstWeekday - 1 + i) % 7)][0],
        name: _weekdayNames[(gridFirstWeekday - 1 + i) % 7],
      ),
  ];
}

class _EnglishCalendarLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _EnglishCalendarLocalizationsDelegate(this.firstDayIndex);
  final int firstDayIndex;

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      Future.value(_EnglishCalendarLocalizations(firstDayIndex));

  @override
  bool shouldReload(_EnglishCalendarLocalizationsDelegate old) =>
      old.firstDayIndex != firstDayIndex;
}

class _EnglishCalendarLocalizations extends DefaultMaterialLocalizations {
  const _EnglishCalendarLocalizations(this._firstDayIndex);
  final int _firstDayIndex;

  @override
  int get firstDayOfWeekIndex => _firstDayIndex;
}

/// Row of weekday letters whose accessible names are the full weekday names,
/// so a narrow `T` or `S` is never announced ambiguously.
class WeekdayHeaderRow extends StatelessWidget {
  const WeekdayHeaderRow(this.calendar, {super.key, this.style});
  final CalendarFormatPreferences calendar;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final day in calendar.weekdayHeaders)
        Expanded(
          child: Semantics(
            label: day.name,
            container: true,
            excludeSemantics: true,
            child: Center(child: Text(day.letter, style: style)),
          ),
        ),
    ],
  );
}

class CalendarFormatSettings extends StatefulWidget {
  const CalendarFormatSettings(this.session, {super.key});
  final Session session;

  @override
  State<CalendarFormatSettings> createState() => _CalendarFormatSettingsState();
}

class _CalendarFormatSettingsState extends State<CalendarFormatSettings> {
  static final _exampleDate = DateTime(2026, 1, 2);

  bool _saving = false;

  Future<void> _save(String key, String value) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.session.preference(key, value);
    } catch (_) {
      if (mounted) message(context, 'Could not save this preference.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final calendar = CalendarFormatPreferences.fromPrefs(
      widget.session.book!.prefs,
    );
    return PageBody('Calendar Format', [
      Panel([
        Text('Date example', style: context.type.titleLarge),
        Text(calendar.dateLabel(_exampleDate), style: context.type.titleLarge),
        WeekdayHeaderRow(
          calendar,
          style: context.type.labelSmall?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        const Text(
          'One known date, 2 January 2026, shown in the selected format.',
        ),
      ]),
      Panel([
        Text('Date format', style: context.type.titleLarge),
        choices<DateDisplayFormat>(
          {
            DateDisplayFormat.short: 'Short · ${dayLabel(_exampleDate)}',
            DateDisplayFormat.iso: 'ISO · ${isoDayLabel(_exampleDate)}',
          },
          calendar.dateFormat,
          (format) {
            if (!_saving && format != calendar.dateFormat) {
              _save(calendarDateFormatKey, format.value);
            }
          },
        ),
        const Text(
          'Labels only. Stored dates, budget cycles, filters and exports '
          'do not change.',
        ),
      ]),
      Panel([
        Text('Date picker entry mode', style: context.type.titleLarge),
        choices<DatePickerEntryChoice>(
          {
            DatePickerEntryChoice.calendar: 'Calendar',
            DatePickerEntryChoice.typed: 'Typed',
          },
          calendar.pickerEntry,
          (mode) {
            if (!_saving && mode != calendar.pickerEntry) {
              _save(calendarDatePickerEntryModeKey, mode.value);
            }
          },
        ),
        const Text(
          'Typed entry follows the hint shown in the picker. Picker text '
          'stays in English.',
        ),
        const SizedBox(height: 12),
        Text('First weekday', style: context.type.titleLarge),
        choices<CalendarFirstWeekday>(
          {for (final day in CalendarFirstWeekday.values) day: day.label},
          calendar.firstWeekday,
          (day) {
            if (!_saving && day != calendar.firstWeekday) {
              _save(calendarFirstWeekdayKey, day.value);
            }
          },
        ),
        const Text(
          'Default keeps the current calendar weeks. Monday and Sunday set '
          'the week start in calendar grids and date pickers.',
        ),
      ]),
    ]);
  }
}
