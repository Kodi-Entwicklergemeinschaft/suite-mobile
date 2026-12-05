import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/utils/listing_utils.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';

void main() {
  group('formatDate', () {
    test('formats local ISO date as dd.mm.yyyy', () {
      expect(formatDate('2024-01-05T14:30:00'), '05.01.2024');
    });

    test('returns input when unparseable', () {
      expect(formatDate('not a date'), 'not a date');
      expect(formatDate(''), '');
    });
  });

  group('formatDateTime', () {
    test('formats as dd.mm.yyyy hh:mm', () {
      expect(formatDateTime('2024-01-15T04:07:00'), '15.01.2024 04:07');
    });

    test('returns input when unparseable', () {
      expect(formatDateTime('garbage'), 'garbage');
    });
  });

  group('formatTime', () {
    test('formats as hh:mm', () {
      expect(formatTime('2024-01-15T09:05:00'), '09:05');
    });

    test('returns input when unparseable', () {
      expect(formatTime('x'), 'x');
    });
  });

  group('formatUpcomingOccurrence', () {
    test('start and end differ -> start datetime and end time', () {
      expect(
        formatUpcomingOccurrence('2026-10-04T11:00:00', '2026-10-04T12:00:00'),
        '04.10.2026 11:00 - 12:00',
      );
    });

    test('same start and end -> only start', () {
      expect(
        formatUpcomingOccurrence('2026-10-04T11:00:00', '2026-10-04T11:00:00'),
        '04.10.2026 11:00',
      );
    });

    test('missing/empty end -> only start', () {
      expect(
        formatUpcomingOccurrence('2026-10-04T11:00:00', null),
        '04.10.2026 11:00',
      );
      expect(
        formatUpcomingOccurrence('2026-10-04T11:00:00', ''),
        '04.10.2026 11:00',
      );
    });

    test('missing start falls back to end, or empty string', () {
      expect(
        formatUpcomingOccurrence(null, '2026-10-04T12:00:00'),
        '04.10.2026 12:00',
      );
      expect(
        formatUpcomingOccurrence('', '2026-10-04T12:00:00'),
        '04.10.2026 12:00',
      );
      expect(formatUpcomingOccurrence(null, null), '');
    });
  });

  group('getTagColor', () {
    test('parses #rrggbb hex', () {
      expect(getTagColor('#ff0000'), const Color(0xffff0000));
      expect(getTagColor('#00ff7f'), const Color(0xff00ff7f));
    });

    test('null or invalid -> grey', () {
      expect(getTagColor(null), Colors.grey);
      expect(getTagColor('zzz'), Colors.grey);
      expect(getTagColor(''), Colors.grey);
    });
  });

  group('getDateRange', () {
    test('event start and different end -> range', () {
      final l = ListingModel(
        eventStart: '2026-01-15T10:00:00',
        eventEnd: '2026-03-31T10:00:00',
      );
      expect(getDateRange(l), '15.01.2026 - 31.03.2026');
    });

    test('same day start/end -> single date', () {
      final l = ListingModel(
        eventStart: '2026-01-15T10:00:00',
        eventEnd: '2026-01-15T18:00:00',
      );
      expect(getDateRange(l), '15.01.2026');
    });

    test('start only -> single date', () {
      expect(
        getDateRange(ListingModel(eventStart: '2026-01-15T10:00:00')),
        '15.01.2026',
      );
    });

    test('falls back to publishAt then createdAt then null', () {
      expect(
        getDateRange(
          ListingModel(
            publishAt: '2026-02-02T00:00:00',
            createdAt: '2026-01-01T00:00:00',
          ),
        ),
        '02.02.2026',
      );
      expect(
        getDateRange(ListingModel(createdAt: '2026-01-01T00:00:00')),
        '01.01.2026',
      );
      expect(getDateRange(ListingModel()), isNull);
    });

    test('empty strings are treated as absent', () {
      expect(
        getDateRange(
          ListingModel(
            eventStart: '',
            publishAt: '',
            createdAt: '2026-01-01T00:00:00',
          ),
        ),
        '01.01.2026',
      );
    });
  });
}
