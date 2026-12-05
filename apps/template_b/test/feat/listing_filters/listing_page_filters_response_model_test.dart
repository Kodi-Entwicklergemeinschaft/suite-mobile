import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/listing_filters/data/models/listing_page_filters_response_model.dart';

void main() {
  group('ListingPageFiltersResponseModel', () {
    test(
      'parses filters, groups, and options from the app-config envelope',
      () {
        final model = ListingPageFiltersResponseModel().fromJson({
          'success': true,
          'data': {
            'filters': [
              {
                'key': 'time_filter',
                'type': 'time',
                'label': 'When',
                'options': [
                  {'key': 'today', 'label': 'Today'},
                  {'key': 'tomorrow', 'label': 'Tomorrow'},
                ],
              },
            ],
          },
          'message': 'Operation completed successfully',
          'timestamp': '2026-07-06T13:05:02.330Z',
          'path': '/api/app-config/listing-page-filters?category_slug=events',
          'statusCode': 200,
        });

        expect(model.filters, hasLength(1));
        expect(model.filters.single.key, 'time_filter');
        expect(model.filters.single.options, hasLength(2));
        expect(model.filters.single.options.first.key, 'today');
        expect(model.filters.single.options.last.key, 'tomorrow');
      },
    );

    test('falls back to a top-level filters key when there is no envelope', () {
      final model = ListingPageFiltersResponseModel().fromJson({
        'filters': [
          {
            'key': 'price',
            'type': 'string',
            'label': 'Price',
            'options': [
              {'key': 'free', 'label': 'Free'},
            ],
          },
        ],
      });

      expect(model.filters, hasLength(1));
      expect(model.filters.single.key, 'price');
    });

    test('defaults to an empty list when filters is missing', () {
      final model = ListingPageFiltersResponseModel().fromJson({});
      expect(model.filters, isEmpty);
    });

    test(
      'parses option-level queryParams, requireLogin, and requireFeature',
      () {
        final model = ListingPageFiltersResponseModel().fromJson({
          'data': {
            'filters': [
              {
                'key': 'listingScope',
                'type': 'singleselect',
                'label': 'Events',
                'options': [
                  {'key': 'all', 'label': 'All Events'},
                  {
                    'key': 'my_favorites',
                    'label': 'My Events',
                    'queryParams': {'favoritesOnly': 'true'},
                    'requireLogin': true,
                    'requireFeature': 'favourites',
                  },
                ],
              },
            ],
          },
        });

        final options = model.filters.single.options;
        final allOption = options.first;
        final myFavoritesOption = options.last;

        expect(allOption.queryParams, isNull);
        expect(allOption.requireLogin, isNull);
        expect(allOption.requireFeature, isNull);

        expect(myFavoritesOption.queryParams, {'favoritesOnly': 'true'});
        expect(myFavoritesOption.requireLogin, isTrue);
        expect(myFavoritesOption.requireFeature, 'favourites');
      },
    );
  });
}
