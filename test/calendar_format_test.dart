import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindful_spend/features/calendar_format_settings.dart';

void main() {
  group('CalendarFormatPreferences defaults', () {
    test('unset and invalid values fall back to short, calendar, default', () {
      for (final prefs in <Map<String, String>>{
        {},
        {
          'calendar_date_format': 'bogus',
          'calendar_date_picker_entry_mode': 'bogus',
          'calendar_first_weekday': 'bogus',
        },
      }) {
        final calendar = CalendarFormatPreferences.fromPrefs(prefs);
        expect(calendar.dateFormat, DateDisplayFormat.short);
        expect(calendar.pickerEntry, DatePickerEntryChoice.calendar);
        expect(calendar.firstWeekday, CalendarFirstWeekday.defaultWeekday);
        expect(calendar.dateLabel(DateTime(2026, 1, 2)), '2 Jan 2026');
      }
    });
  });

  group('date labels', () {
    test('short format keeps the current English day label', () {
      final calendar = CalendarFormatPreferences.fromPrefs({});
      expect(calendar.dateLabel(DateTime(2026, 1, 2)), '2 Jan 2026');
      expect(calendar.dateLabel(DateTime(2025, 12, 31)), '31 Dec 2025');
    });

    test(
      'ISO format pads month and day across a month boundary and leap day',
      () {
        final calendar = CalendarFormatPreferences.fromPrefs({
          'calendar_date_format': 'iso',
        });
        expect(calendar.dateLabel(DateTime(2026, 1, 2)), '2026-01-02');
        expect(calendar.dateLabel(DateTime(2024, 1, 31)), '2024-01-31');
        expect(calendar.dateLabel(DateTime(2024, 2, 1)), '2024-02-01');
        expect(calendar.dateLabel(DateTime(2024, 2, 29)), '2024-02-29');
        expect(calendar.dateLabel(DateTime(2024, 3, 1)), '2024-03-01');
        expect(calendar.dateLabel(DateTime(2024, 2, 29, 23, 59)), '2024-02-29');
      },
    );

    test('month and cycle labels follow the chosen format', () {
      final short = CalendarFormatPreferences.fromPrefs({});
      final iso = CalendarFormatPreferences.fromPrefs({
        'calendar_date_format': 'iso',
      });
      expect(short.monthLabel(2026, 6), 'Jun 2026');
      expect(iso.monthLabel(2026, 6), '2026-06');

      final juneCycle = (
        start: DateTime(2026, 6, 1),
        end: DateTime(2026, 7, 1),
      );
      final midMonthCycle = (
        start: DateTime(2026, 6, 15),
        end: DateTime(2026, 7, 15),
      );
      expect(short.cycleLabel(juneCycle), 'Jun');
      expect(iso.cycleLabel(juneCycle), '2026-06');
      expect(short.cycleLabel(midMonthCycle), '15 Jun');
      expect(iso.cycleLabel(midMonthCycle), '2026-06-15');
    });
  });

  group('picker configuration', () {
    test('calendar and typed map to exclusive Flutter entry modes', () {
      expect(
        CalendarFormatPreferences.fromPrefs({}).flutterEntryMode,
        DatePickerEntryMode.calendarOnly,
      );
      expect(
        CalendarFormatPreferences.fromPrefs({
          'calendar_date_picker_entry_mode': 'typed',
        }).flutterEntryMode,
        DatePickerEntryMode.inputOnly,
      );
    });

    test('first weekday keeps English and aligns default with Monday', () {
      final fallback = CalendarFormatPreferences.fromPrefs({});
      final monday = CalendarFormatPreferences.fromPrefs({
        'calendar_first_weekday': 'monday',
      });
      final sunday = CalendarFormatPreferences.fromPrefs({
        'calendar_first_weekday': 'sunday',
      });

      // Default aligns app grids and date pickers on Monday.
      expect(fallback.gridFirstWeekday, DateTime.monday);
      expect(monday.gridFirstWeekday, DateTime.monday);
      expect(sunday.gridFirstWeekday, DateTime.sunday);

      for (final calendar in [fallback, monday, sunday]) {
        expect(calendar.pickerLocale.languageCode, 'en');
      }
      expect(fallback.pickerLocale.countryCode, 'GB');
      expect(monday.pickerLocale.countryCode, 'GB');
      expect(sunday.pickerLocale.countryCode, 'US');

      expect(fallback.weekdayHeaders.map((day) => day.name), [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ]);
      expect(sunday.weekdayHeaders.map((day) => day.letter), [
        'S',
        'M',
        'T',
        'W',
        'T',
        'F',
        'S',
      ]);
    });

    testWidgets('pickerBuilder firstDayOfWeekIndex matches gridFirstWeekday', (
      tester,
    ) async {
      Future<int> firstDayFor(Map<String, String> prefs) async {
        final calendar = CalendarFormatPreferences.fromPrefs(prefs);
        int? resolved;
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(calendar.firstWeekday),
            home: Builder(
              builder: (context) => calendar.pickerBuilder(
                context,
                Builder(
                  builder: (pickerContext) {
                    resolved = MaterialLocalizations.of(
                      pickerContext,
                    ).firstDayOfWeekIndex;
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return resolved!;
      }

      // DateTime.monday % 7 == 1, DateTime.sunday % 7 == 0.
      expect(await firstDayFor({}), DateTime.monday % 7);
      expect(
        await firstDayFor({'calendar_first_weekday': 'monday'}),
        DateTime.monday % 7,
      );
      expect(
        await firstDayFor({'calendar_first_weekday': 'sunday'}),
        DateTime.sunday % 7,
      );
    });
  });
}
