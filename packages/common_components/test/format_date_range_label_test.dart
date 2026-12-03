import 'package:common_components/src/utils/datetimehelper/date_time_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DateTimeHelper.formatDateRangeLabel', () {
    test('single day ends with a dot after the month', () {
      final day = DateTime(2026, 10, 31);
      expect(DateTimeHelper.formatDateRangeLabel(day, day), '31.10.');
    });

    test('same day with different times is a single day', () {
      expect(
        DateTimeHelper.formatDateRangeLabel(
          DateTime(2026, 10, 31, 8),
          DateTime(2026, 10, 31, 20),
        ),
        '31.10.',
      );
    });

    test('range puts a dot after both months', () {
      expect(
        DateTimeHelper.formatDateRangeLabel(
          DateTime(2026, 4, 1),
          DateTime(2026, 4, 15),
        ),
        '01.04. – 15.04.',
      );
    });
  });
}
