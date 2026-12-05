import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/listing_filters/utils/time_filter_resolver.dart';

void main() {
  group('resolveTimeFilterRange', () {
    test('today resolves to the start and end of the current day', () {
      final now = DateTime.now();
      final range = resolveTimeFilterRange(timeFilterKey: 'today');

      expect(range, isNotNull);
      expect(range!.from, DateTime(now.year, now.month, now.day));
      expect(range.to, DateTime(now.year, now.month, now.day, 23, 59, 59));
    });

    test('this_week resolves to Monday through Sunday of the current week', () {
      final today = DateTime.now();
      final monday = today.subtract(Duration(days: today.weekday - 1));
      final sunday = monday.add(const Duration(days: 6));
      final range = resolveTimeFilterRange(timeFilterKey: 'this_week');

      expect(range, isNotNull);
      expect(range!.from, DateTime(monday.year, monday.month, monday.day));
      expect(
        range.to,
        DateTime(sunday.year, sunday.month, sunday.day, 23, 59, 59),
      );
    });

    test(
      'this_month resolves to the first through last day of the current month',
      () {
        final today = DateTime.now();
        final firstDay = DateTime(today.year, today.month, 1);
        final lastDay = DateTime(
          today.year,
          today.month + 1,
          1,
        ).subtract(const Duration(days: 1));
        final range = resolveTimeFilterRange(timeFilterKey: 'this_month');

        expect(range, isNotNull);
        expect(
          range!.from,
          DateTime(firstDay.year, firstDay.month, firstDay.day),
        );
        expect(
          range.to,
          DateTime(lastDay.year, lastDay.month, lastDay.day, 23, 59, 59),
        );
      },
    );

    test('returns null for an unrecognized key', () {
      expect(resolveTimeFilterRange(timeFilterKey: 'unknown'), isNull);
    });

    test('returns null when there is no selection', () {
      expect(resolveTimeFilterRange(), isNull);
    });
  });
}
