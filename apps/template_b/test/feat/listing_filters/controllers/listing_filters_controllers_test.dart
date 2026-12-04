import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/listing_filters/controllers/listing_filter_selection_state.dart';
import 'package:template_b/feat/listing_filters/controllers/listing_filters_draft_provider.dart';
import 'package:template_b/feat/listing_filters/controllers/listing_filters_provider.dart';
import 'package:template_b/feat/listing_filters/data/models/listing_page_filters_response_model.dart';
import 'package:template_b/feat/listing_filters/data/repositories/listing_filters_repository_impl.dart';
import 'package:template_b/feat/listing_filters/domain/repositories/listing_filters_repository.dart';
import 'package:template_b/feat/listing_filters/domain/usecases/get_listing_page_filters_usecase.dart';

import '../../../helpers/home_listing_api.dart';
import '../../../helpers/mocks.dart';
import '../../../helpers/provider_container.dart';

class MockFiltersRepo extends Mock implements ListingFiltersRepository {}

void main() {
  group('ListingFilterSelectionState', () {
    test('isEmpty', () {
      expect(const ListingFilterSelectionState().isEmpty, isTrue);
      expect(
        const ListingFilterSelectionState(
          genericSelections: {'g': <String>{}},
          extraQueryParamsByGroup: {'g': <String, String>{}},
        ).isEmpty,
        isTrue,
      );
      expect(
        const ListingFilterSelectionState(
          genericSelections: {
            'g': {'a'},
          },
        ).isEmpty,
        isFalse,
      );
      expect(
        const ListingFilterSelectionState(timeFilterKey: 't').isEmpty,
        isFalse,
      );
      expect(
        ListingFilterSelectionState(customDate: DateTime(2020)).isEmpty,
        isFalse,
      );
    });

    test('copyWith clear flags', () {
      final s = ListingFilterSelectionState(
        timeFilterKey: 't',
        customDate: DateTime(2020),
        customFromDate: DateTime(2020),
        customToDate: DateTime(2021),
      );
      final c = s.copyWith(
        clearTimeFilterKey: true,
        clearCustomDate: true,
        clearCustomFromDate: true,
        clearCustomToDate: true,
      );
      expect(c.isEmpty, isTrue);
      expect(s.copyWith().timeFilterKey, 't');
    });
  });

  group('ListingFiltersDraftNotifier', () {
    late ProviderContainer c;
    ListingFilterSelectionState read() => c.read(listingFiltersDraftProvider);
    ListingFiltersDraftNotifier n() =>
        c.read(listingFiltersDraftProvider.notifier);
    const all = ['-', 'a', 'b'];

    setUp(() {
      c = makeContainer();
      c.listen(listingFiltersDraftProvider, (_, _) {});
    });

    test('starts empty and seed replaces', () {
      expect(read().isEmpty, isTrue);
      n().seed(const ListingFilterSelectionState(timeFilterKey: 'today'));
      expect(read().timeFilterKey, 'today');
    });

    test('multi select toggles an option', () {
      n().toggleMultiSelect('g', 'a', all);
      expect(read().genericSelections['g'], {'a'});
      n().toggleMultiSelect('g', 'a', all);
      expect(read().genericSelections['g'], isEmpty);
    });

    test('selecting all individual options auto-selects "All"', () {
      n().toggleMultiSelect('g', 'a', all);
      n().toggleMultiSelect('g', 'b', all);
      expect(read().genericSelections['g'], {'a', 'b', '-'});
    });

    test('deselecting one option drops "All"', () {
      n().toggleMultiSelect('g', '-', all);
      expect(read().genericSelections['g'], {'-', 'a', 'b'});
      n().toggleMultiSelect('g', 'a', all);
      expect(read().genericSelections['g'], {'b'});
    });

    test('toggling "All" when active clears the group', () {
      n().toggleMultiSelect('g', '-', all);
      n().toggleMultiSelect('g', '-', all);
      expect(read().genericSelections['g'], isEmpty);
    });

    test('groups are independent', () {
      n().toggleMultiSelect('g1', 'a', all);
      n().toggleMultiSelect('g2', 'b', all);
      expect(read().genericSelections['g1'], {'a'});
      expect(read().genericSelections['g2'], {'b'});
    });

    test('single select behaves like radio and stores queryParams', () {
      const o1 = ListingFilterOptionModel(
        key: 'x',
        queryParams: {'fav': 'true'},
      );
      const o2 = ListingFilterOptionModel(key: 'y');
      n().selectSingleSelectOption('g', o1);
      expect(read().genericSelections['g'], {'x'});
      expect(read().extraQueryParamsByGroup['g'], {'fav': 'true'});
      n().selectSingleSelectOption('g', o2);
      expect(read().genericSelections['g'], {'y'});
      expect(read().extraQueryParamsByGroup['g'], isEmpty);
      n().selectSingleSelectOption('g', o2);
      expect(read().genericSelections['g'], isEmpty);
    });

    test('single select with null key is ignored', () {
      n().selectSingleSelectOption('g', const ListingFilterOptionModel());
      expect(read().genericSelections, isEmpty);
    });

    test('selectTimeOption toggles and clears date range', () {
      n().setCustomFromDate(DateTime(2026, 1, 1));
      n().selectTimeOption('today');
      expect(read().timeFilterKey, 'today');
      expect(read().customFromDate, isNull);
      n().selectTimeOption('today');
      expect(read().timeFilterKey, isNull);
    });

    test('setCustomDate clears From/To', () {
      n().setCustomFromDate(DateTime(2026, 1, 1));
      n().setCustomDate(DateTime(2026, 2, 2), timeFilterKey: 'custom_date');
      expect(read().timeFilterKey, 'custom_date');
      expect(read().customDate, DateTime(2026, 2, 2));
      expect(read().customFromDate, isNull);
      expect(read().customToDate, isNull);
      n().clearCustomDateSelection();
      expect(read().timeFilterKey, isNull);
      expect(read().customDate, isNull);
    });

    test('setCustomFromDate clears time options and invalid To date', () {
      n().selectTimeOption('today');
      n().setCustomToDate(DateTime(2026, 1, 5));
      expect(read().timeFilterKey, isNull);
      n().setCustomFromDate(DateTime(2026, 1, 10));
      expect(read().customToDate, isNull, reason: 'to < from is invalid');
      n().setCustomToDate(DateTime(2026, 1, 20));
      n().setCustomFromDate(DateTime(2026, 1, 15));
      expect(read().customToDate, DateTime(2026, 1, 20));
      expect(read().customFromDate, DateTime(2026, 1, 15));
    });

    test('reset empties everything', () {
      n().selectTimeOption('today');
      n().toggleMultiSelect('g', 'a', all);
      n().reset();
      expect(read().isEmpty, isTrue);
    });

    test('draft is auto disposed', () {
      final c2 = makeContainer();
      final sub = c2.listen(listingFiltersDraftProvider, (_, _) {});
      c2.read(listingFiltersDraftProvider.notifier).selectTimeOption('x');
      sub.close();
      return Future<void>.delayed(Duration.zero).then((_) {
        expect(c2.read(listingFiltersDraftProvider).isEmpty, isTrue);
      });
    });
  });

  group('selection provider family', () {
    test('set, clear and key isolation', () {
      final c = makeContainer();
      c.listen(listingFiltersSelectionProviderFamily('a'), (_, _) {});
      c.listen(listingFiltersSelectionProviderFamily('b'), (_, _) {});
      c
          .read(listingFiltersSelectionProviderFamily('a').notifier)
          .setSelected(const ListingFilterSelectionState(timeFilterKey: 't'));
      expect(
        c.read(listingFiltersSelectionProviderFamily('a')).timeFilterKey,
        't',
      );
      expect(
        c.read(listingFiltersSelectionProviderFamily('b')).isEmpty,
        isTrue,
      );
      c.read(listingFiltersSelectionProviderFamily('a').notifier).clear();
      expect(
        c.read(listingFiltersSelectionProviderFamily('a')).isEmpty,
        isTrue,
      );
    });
  });

  group('repository / use case', () {
    test(
      'repository sends category (and subcategory when non-empty)',
      () async {
        final api = MockApiHelper();
        stubGet<ListingPageFiltersResponseModel>(
          api,
          Right(ListingPageFiltersResponseModel()),
        );
        final repo = ListingFiltersRepositoryImpl(api);
        await repo.getListingPageFilters(categorySlug: 'events');
        var c = captureGet<ListingPageFiltersResponseModel>(api);
        expect(c.path, '/api/app-config/listing-page-filters');
        expect(c.params, {'category_slug': 'events'});
        clearInteractions(api);
        await repo.getListingPageFilters(
          categorySlug: 'events',
          subcategorySlug: '',
        );
        c = captureGet<ListingPageFiltersResponseModel>(api);
        expect(c.params, {'category_slug': 'events'});
        clearInteractions(api);
        await repo.getListingPageFilters(
          categorySlug: 'events',
          subcategorySlug: 'music',
        );
        c = captureGet<ListingPageFiltersResponseModel>(api);
        expect(c.params, {
          'category_slug': 'events',
          'subcategory_slug': 'music',
        });
      },
    );

    test('repository propagates Left', () async {
      final api = MockApiHelper();
      final e = Exception('x');
      stubGet<ListingPageFiltersResponseModel>(api, Left(e));
      final r = await ListingFiltersRepositoryImpl(
        api,
      ).getListingPageFilters(categorySlug: 'a');
      expect(r, Left<Exception, ListingPageFiltersResponseModel>(e));
    });

    test('use case delegates', () async {
      final repo = MockFiltersRepo();
      when(
        () => repo.getListingPageFilters(
          categorySlug: any(named: 'categorySlug'),
          subcategorySlug: any(named: 'subcategorySlug'),
        ),
      ).thenAnswer((_) async => Right(ListingPageFiltersResponseModel()));
      await GetListingPageFiltersUseCase(repository: repo)(
        const GetListingPageFiltersParams(
          categorySlug: 'c',
          subcategorySlug: 's',
        ),
      );
      verify(
        () =>
            repo.getListingPageFilters(categorySlug: 'c', subcategorySlug: 's'),
      ).called(1);
    });
  });

  group('listingPageFiltersProviderFamily', () {
    late MockFiltersRepo repo;
    setUp(() => repo = MockFiltersRepo());

    ProviderContainer container() => makeContainer(
      overrides: [listingFiltersRepositoryProvider.overrideWithValue(repo)],
    );

    test('empty category short-circuits without fetching', () async {
      final c = container();
      final r = await c.read(
        listingPageFiltersProviderFamily((
          categorySlug: '',
          subcategorySlug: null,
        )).future,
      );
      expect(r, isEmpty);
      verifyNever(
        () => repo.getListingPageFilters(
          categorySlug: any(named: 'categorySlug'),
          subcategorySlug: any(named: 'subcategorySlug'),
        ),
      );
    });

    test('returns filter groups on success', () async {
      when(
        () => repo.getListingPageFilters(
          categorySlug: any(named: 'categorySlug'),
          subcategorySlug: any(named: 'subcategorySlug'),
        ),
      ).thenAnswer(
        (_) async => Right(
          ListingPageFiltersResponseModel(
            filters: const [
              ListingFilterGroupModel(key: 'g', type: 'multiselect'),
            ],
          ),
        ),
      );
      final c = container();
      final r = await c.read(
        listingPageFiltersProviderFamily((
          categorySlug: 'events',
          subcategorySlug: null,
        )).future,
      );
      expect(r.single.key, 'g');
    });

    test('folds errors into empty list', () async {
      when(
        () => repo.getListingPageFilters(
          categorySlug: any(named: 'categorySlug'),
          subcategorySlug: any(named: 'subcategorySlug'),
        ),
      ).thenAnswer((_) async => Left(Exception('e')));
      final c = container();
      final r = await c.read(
        listingPageFiltersProviderFamily((
          categorySlug: 'events',
          subcategorySlug: 'x',
        )).future,
      );
      expect(r, isEmpty);
    });
  });
}
