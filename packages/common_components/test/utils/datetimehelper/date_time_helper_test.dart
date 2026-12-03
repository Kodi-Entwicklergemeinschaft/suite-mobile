import 'package:common_components/src/utils/datetimehelper/date_time_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locale/translation_registry.dart';

import '../../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
    final registry = TranslationRegistry.instance;
    registry.clear();
    registry.registerTranslations('en', {
      'dt_weekday_abbr_mon': 'Mon',
      'dt_weekday_abbr_tue': 'Tue',
      'dt_weekday_abbr_wed': 'Wed',
      'dt_weekday_abbr_thu': 'Thu',
      'dt_weekday_abbr_fri': 'Fri',
      'dt_weekday_abbr_sat': 'Sat',
      'dt_weekday_abbr_sun': 'Sun',
      'dt_weekday_full_mon': 'Monday',
      'dt_weekday_full_tue': 'Tuesday',
      'dt_weekday_full_wed': 'Wednesday',
      'dt_weekday_full_thu': 'Thursday',
      'dt_weekday_full_fri': 'Friday',
      'dt_weekday_full_sat': 'Saturday',
      'dt_weekday_full_sun': 'Sunday',
      'dt_month_abbr_jan': 'Jan',
      'dt_month_abbr_feb': 'Feb',
      'dt_month_abbr_mar': 'Mar',
      'dt_month_abbr_apr': 'Apr',
      'dt_month_abbr_may': 'May',
      'dt_month_abbr_jun': 'Jun',
      'dt_month_abbr_jul': 'Jul',
      'dt_month_abbr_aug': 'Aug',
      'dt_month_abbr_sep': 'Sep',
      'dt_month_abbr_oct': 'Oct',
      'dt_month_abbr_nov': 'Nov',
      'dt_month_abbr_dec': 'Dec',
      'dt_month_full_jan': 'January',
      'dt_month_full_feb': 'February',
      'dt_month_full_mar': 'March',
      'dt_month_full_apr': 'April',
      'dt_month_full_may': 'May',
      'dt_month_full_jun': 'June',
      'dt_month_full_jul': 'July',
      'dt_month_full_aug': 'August',
      'dt_month_full_sep': 'September',
      'dt_month_full_oct': 'October',
      'dt_month_full_nov': 'November',
      'dt_month_full_dec': 'December',
      'dt_bis_prefix': 'Until',
      'dt_today': 'Today',
      'dt_tomorrow': 'Tomorrow',
      'dt_time_suffix': 'Uhr',
    });
  });

  group('DateTimeHelper parsing/serialisation', () {
    test('parseUtcToLocal parses valid utc string', () {
      final result = DateTimeHelper.parseUtcToLocal('2023-01-01T12:00:00Z');
      expect(result, isA<DateTime>());
      expect(result!.isUtc, false);
    });

    test('parseUtcToLocal returns null for null', () {
      expect(DateTimeHelper.parseUtcToLocal(null), isNull);
    });

    test('parseUtcToLocal returns null for invalid string', () {
      expect(DateTimeHelper.parseUtcToLocal('invalid'), isNull);
    });

    test('toUtcIsoString serialises local to utc iso', () {
      final local = DateTime(2023, 1, 1, 12, 0, 0);
      final result = DateTimeHelper.toUtcIsoString(local);
      expect(result, isNotNull);
      expect(result!.endsWith('Z'), true);
    });

    test('toUtcIsoString returns null for null', () {
      expect(DateTimeHelper.toUtcIsoString(null), isNull);
    });
  });

  group('DateTimeHelper predicates', () {
    test('isSameDay returns true for same day', () {
      final a = DateTime(2023, 5, 12, 10, 0);
      final b = DateTime(2023, 5, 12, 23, 59);
      expect(DateTimeHelper.isSameDay(a, b), true);
    });

    test('isSameDay returns false for different day', () {
      final a = DateTime(2023, 5, 12, 10, 0);
      final b = DateTime(2023, 5, 13, 0, 0);
      expect(DateTimeHelper.isSameDay(a, b), false);
    });

    test('isToday/isTomorrow/isPast/isFuture', () {
      final now = DateTime.now();
      expect(DateTimeHelper.isToday(now), true);
      expect(DateTimeHelper.isTomorrow(now.add(const Duration(days: 1))), true);
      expect(
        DateTimeHelper.isPast(now.subtract(const Duration(days: 1))),
        true,
      );
      expect(DateTimeHelper.isFuture(now.add(const Duration(days: 1))), true);
    });

    test('isInDateRange inclusive', () {
      final dt = DateTime(2023, 5, 12);
      final start = DateTime(2023, 5, 12);
      final end = DateTime(2023, 5, 14);
      expect(DateTimeHelper.isInDateRange(dt, start, end), true);
      expect(DateTimeHelper.isInDateRange(end, start, end), true);
    });
  });

  group('DateTimeHelper date-math', () {
    test('startOfDay and endOfDay', () {
      final dt = DateTime(2023, 5, 12, 14, 30, 45, 123);
      expect(DateTimeHelper.startOfDay(dt), DateTime(2023, 5, 12));
      expect(DateTimeHelper.endOfDay(dt).hour, 23);
      expect(DateTimeHelper.endOfDay(dt).minute, 59);
      expect(DateTimeHelper.endOfDay(dt).second, 59);
    });
  });

  group('DateTimeHelper formatters', () {
    test('formatTime', () {
      expect(DateTimeHelper.formatTime(DateTime(2023, 1, 1, 9, 5)), '09:05');
    });

    test('formatEventTime special cases', () {
      expect(DateTimeHelper.formatEventTime(null), '');
      final midnightStart = DateTime(2023, 1, 1, 0, 0);
      final midnightEnd = DateTime(2023, 1, 1, 0, 0);
      expect(DateTimeHelper.formatEventTime(midnightStart, midnightEnd), '');
      final sameMinuteStart = DateTime(2023, 1, 1, 19, 0);
      final sameMinuteEnd = DateTime(2023, 1, 1, 19, 0);
      expect(
        DateTimeHelper.formatEventTime(sameMinuteStart, sameMinuteEnd),
        '19:00',
      );
      expect(
        DateTimeHelper.formatEventTime(
          DateTime(2023, 1, 1, 9, 0),
          DateTime(2023, 1, 1, 10, 30),
        ),
        '09:00 – 10:30',
      );
    });

    test('formatShortDate and formatFullDate and formatIsoDate', () {
      final dt = DateTime(2023, 5, 12);
      expect(DateTimeHelper.formatShortDate(dt), '12.05.23');
      expect(DateTimeHelper.formatFullDate(dt), '12.05.2023');
      expect(DateTimeHelper.formatIsoDate(dt), '2023-05-12');
    });

    test('formatDateRangeLabel', () {
      final start = DateTime(2023, 4, 1);
      final end = DateTime(2023, 4, 15);
      expect(DateTimeHelper.formatDateRangeLabel(start, start), '01.04.');
      expect(
          DateTimeHelper.formatDateRangeLabel(start, end), '01.04. – 15.04.');
    });

    testWidgets('formatEventDateRange', (tester) async {
      await tester.pumpWidgetApp(const SizedBox.shrink());
      final start = DateTime(2023, 5, 21);
      expect(DateTimeHelper.formatEventDateRange(null), '');
      expect(DateTimeHelper.formatEventDateRange(start).contains('21.5'), true);
      final end = DateTime(2023, 5, 23);
      expect(
        DateTimeHelper.formatEventDateRange(start, end).contains('–'),
        true,
      );
    });

    testWidgets('formatDateRange', (tester) async {
      await tester.pumpWidgetApp(const SizedBox.shrink());
      final start = DateTime(2023, 9, 27);
      expect(DateTimeHelper.formatDateRange(start).isNotEmpty, true);
      final end = DateTime(2023, 9, 28);
      expect(DateTimeHelper.formatDateRange(start, end).contains('–'), true);
    });

    testWidgets('formatEventDate', (tester) async {
      await tester.pumpWidgetApp(const SizedBox.shrink());
      final start = DateTime(2023, 5, 21, 11, 0);
      expect(DateTimeHelper.formatEventDate(null), '');
      final result = DateTimeHelper.formatEventDate(start);
      expect(result.contains('11:00'), true);
    });

    testWidgets('formatEventDateTime', (tester) async {
      await tester.pumpWidgetApp(const SizedBox.shrink());
      final today = DateTime.now();
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final other = DateTime(2023, 1, 3, 11, 0);
      expect(DateTimeHelper.formatEventDateTime(today).contains('·'), true);
      expect(DateTimeHelper.formatEventDateTime(tomorrow).contains('·'), true);
      expect(DateTimeHelper.formatEventDateTime(other).contains('·'), true);
    });

    testWidgets('formatBisDate', (tester) async {
      await tester.pumpWidgetApp(const SizedBox.shrink());
      expect(DateTimeHelper.formatBisDate(null), '');
      final result = DateTimeHelper.formatBisDate(DateTime(2023, 5, 12));
      expect(result.isNotEmpty, true);
    });

    testWidgets('formatPickupDate', (tester) async {
      await tester.pumpWidgetApp(const SizedBox.shrink());
      expect(DateTimeHelper.formatPickupDate(null), '');
      expect(DateTimeHelper.formatPickupDate('invalid-date'), 'invalid-date');
      final result = DateTimeHelper.formatPickupDate('2023-04-16');
      expect(result.isNotEmpty, true);
      final resultWithYear = DateTimeHelper.formatPickupDate(
        '2023-04-16',
        withYear: true,
      );
      expect(resultWithYear.contains('2023'), true);
    });

    testWidgets('formatEventDateFull', (tester) async {
      await tester.pumpWidgetApp(const SizedBox.shrink());
      expect(DateTimeHelper.formatEventDateFull(null), '');
      expect(
        DateTimeHelper.formatEventDateFull(DateTime(2023, 3, 21)).isNotEmpty,
        true,
      );
    });

    testWidgets('monthAbbr/monthFull/weekdayAbbr/weekdayFull return strings', (
      tester,
    ) async {
      await tester.pumpWidgetApp(const SizedBox.shrink());
      final dt = DateTime(2023, 5, 1);
      expect(DateTimeHelper.monthAbbr(1).isNotEmpty, true);
      expect(DateTimeHelper.monthFull(5).isNotEmpty, true);
      expect(DateTimeHelper.weekdayAbbr(dt).isNotEmpty, true);
      expect(DateTimeHelper.weekdayFull(dt).isNotEmpty, true);
      expect(DateTimeHelper.formatTabDate(dt).isNotEmpty, true);
      expect(DateTimeHelper.formatSelectedDate(dt).isNotEmpty, true);
    });
  });
}
