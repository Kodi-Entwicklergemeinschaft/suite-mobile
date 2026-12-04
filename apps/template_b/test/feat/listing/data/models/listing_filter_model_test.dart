import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/listing/data/models/listing_filter_model.dart';

void main() {
  group('ListingFilterModel.toQueryParams', () {
    test('serializes eventStartFrom/eventStartTo as UTC ISO-8601 strings', () {
      final filter = ListingFilterModel(
        eventStartFrom: DateTime(2026, 3, 1),
        eventStartTo: DateTime(2026, 3, 7, 23, 59, 59),
      );

      final params = filter.toQueryParams();

      expect(
        params['eventStartFrom'],
        DateTime(2026, 3, 1).toUtc().toIso8601String(),
      );
      expect(
        params['eventStartTo'],
        DateTime(2026, 3, 7, 23, 59, 59).toUtc().toIso8601String(),
      );
    });

    test('omits date params when unset', () {
      final params = ListingFilterModel().toQueryParams();

      expect(params.containsKey('eventStartFrom'), isFalse);
      expect(params.containsKey('eventStartTo'), isFalse);
    });

    test('merges extraQueryParams verbatim into the request', () {
      final filter = ListingFilterModel(
        extraQueryParams: {'favoritesOnly': 'true'},
      );

      final params = filter.toQueryParams();

      expect(params['favoritesOnly'], 'true');
    });

    test('omits extraQueryParams when unset', () {
      final params = ListingFilterModel().toQueryParams();

      expect(params.containsKey('favoritesOnly'), isFalse);
    });
  });

  group('ListingFilterModel.copyWith', () {
    test('clearEventDates nulls out both date fields', () {
      final filter = ListingFilterModel(
        eventStartFrom: DateTime(2026, 3, 1),
        eventStartTo: DateTime(2026, 3, 7),
      );

      final cleared = filter.copyWith(clearEventDates: true);

      expect(cleared.eventStartFrom, isNull);
      expect(cleared.eventStartTo, isNull);
    });

    test('preserves existing dates when not provided and not clearing', () {
      final from = DateTime(2026, 3, 1);
      final to = DateTime(2026, 3, 7);
      final filter = ListingFilterModel(eventStartFrom: from, eventStartTo: to);

      final copy = filter.copyWith(page: 2);

      expect(copy.eventStartFrom, from);
      expect(copy.eventStartTo, to);
    });

    test('clearExtraQueryParams nulls out extraQueryParams', () {
      final filter = ListingFilterModel(
        extraQueryParams: {'favoritesOnly': 'true'},
      );

      final cleared = filter.copyWith(clearExtraQueryParams: true);

      expect(cleared.extraQueryParams, isNull);
    });

    test('preserves existing extraQueryParams when not provided', () {
      final filter = ListingFilterModel(
        extraQueryParams: {'favoritesOnly': 'true'},
      );

      final copy = filter.copyWith(page: 2);

      expect(copy.extraQueryParams, {'favoritesOnly': 'true'});
    });
  });
}
