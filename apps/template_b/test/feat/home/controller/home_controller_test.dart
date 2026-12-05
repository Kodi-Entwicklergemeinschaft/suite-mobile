import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/home_screen_constant.dart';
import 'package:template_b/feat/home/controller/banner_carousel_controller.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/home/data/models/company_profile_model.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/home/data/models/update_locality_selection_response_model.dart';
import 'package:template_b/feat/home/domain/usecases/get_company_profiles_usecase.dart';
import 'package:template_b/feat/home/domain/usecases/get_home_config_usecase.dart';
import 'package:template_b/feat/home/domain/usecases/get_localities_usecase.dart';
import 'package:template_b/feat/home/domain/usecases/toggle_locality_usecase.dart';
import 'package:template_b/feat/home/state/banner_carousel_state.dart';
import 'package:template_b/feat/home/state/home_state.dart';
import 'package:template_b/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_b/feat/listing/data/models/listing_response_model.dart';
import 'package:template_b/feat/listing/data/repositories/listing_repository_impl.dart';
import 'package:template_b/feat/listing/domain/repositories/listing_repository.dart';
import 'package:template_b/feat/profile/data/models/faq_model.dart';
import 'package:template_b/feat/profile/domain/usecases/get_faq_usecase.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

import '../../../helpers/provider_container.dart';

class MockGetHomeConfig extends Mock implements GetHomeConfigUseCase {}

class MockGetLocalities extends Mock implements GetLocalitiesUseCase {}

class MockToggleLocality extends Mock implements ToggleLocalityUseCase {}

class MockGetCompanies extends Mock implements GetCompanyProfilesUseCase {}

class MockGetFaq extends Mock implements GetFAQUseCase {}

class MockListingRepository extends Mock implements ListingRepository {}

class FakeLocParams extends Fake implements GetLocalitiesParams {}

class FakeToggleParams extends Fake implements ToggleLocalityParams {}

class FakeCompanyParams extends Fake implements GetCompanyProfilesParams {}

LocalityItem _loc(String id) => LocalityItem(id: id, name: 'N$id');

LocalityListResponse _locResp(
  List<String> ids, {
  List<String> selected = const [],
  bool hasNext = false,
}) => LocalityListResponse(
  items: ids.map(_loc).toList(),
  userSelectedLocalityIds: selected,
  meta: LocalityPaginationMeta(hasNextPage: hasNext),
);

HomeConfigModel _config({
  int max = 3,
  bool withLocalities = true,
  ContentSliderConfig? slider,
  ContentFeedConfig? feed,
}) => HomeConfigModel(
  order: [HomeScreenConstant.searchBar],
  localities: withLocalities ? LocalitiesConfig(maxLocalities: max) : null,
  contentSlider: slider,
  contentFeed: feed,
);

void main() {
  late MockGetHomeConfig getConfig;
  late MockGetLocalities getLocalities;
  late MockToggleLocality toggle;
  late MockGetCompanies getCompanies;
  late MockGetFaq getFaq;
  late MockListingRepository listingRepo;
  late ProviderContainer c;

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(FakeLocParams());
    registerFallbackValue(FakeToggleParams());
    registerFallbackValue(FakeCompanyParams());
    registerFallbackValue(ListingFilterModel());
  });

  setUp(() {
    getConfig = MockGetHomeConfig();
    getLocalities = MockGetLocalities();
    toggle = MockToggleLocality();
    getCompanies = MockGetCompanies();
    getFaq = MockGetFaq();
    listingRepo = MockListingRepository();

    when(
      () => getFaq(any()),
    ).thenAnswer((_) async => Right(FAQModel(title: 'FAQ')));
    when(() => getConfig(any())).thenAnswer((_) async => Right(_config()));
    when(() => getLocalities(any())).thenAnswer(
      (_) async => Right(_locResp(['1', '2', '3'], selected: ['1'])),
    );
    when(() => toggle(any())).thenAnswer(
      (_) async => Right(UpdateLocalitySelectionResponseModel(success: true)),
    );
    when(
      () => getCompanies(any()),
    ).thenAnswer((_) async => Right([CompanyProfileModel(id: 'c1')]));
    when(
      () => listingRepo.getListings(any()),
    ).thenAnswer((_) async => Right(ListingResponseModel(items: [])));

    c = makeContainer(
      overrides: [
        getHomeConfigUseCaseProvider.overrideWithValue(getConfig),
        getLocalitiesUseCaseProvider.overrideWithValue(getLocalities),
        toggleLocalityUseCaseProvider.overrideWithValue(toggle),
        getCompanyProfilesUseCaseProvider.overrideWithValue(getCompanies),
        getFAQUseCaseProvider.overrideWithValue(getFaq),
        listingRepositoryProvider.overrideWithValue(listingRepo),
      ],
    );
    c.listen(homeProvider, (_, _) {});
  });

  HomeState read() => c.read(homeProvider);
  HomeNotifier n() => c.read(homeProvider.notifier);

  test('initial state is empty; FAQ loads in microtask', () async {
    expect(read().config, isNull);
    expect(read().isSuccess, isFalse);
    expect(read().faqData, isNull);
    await pumpEventQueue();
    expect(read().faqData!.title, 'FAQ');
  });

  test('FAQ failure leaves state untouched', () async {
    when(() => getFaq(any())).thenAnswer((_) async => Left(Exception('x')));
    final c2 = makeContainer(
      overrides: [
        getHomeConfigUseCaseProvider.overrideWithValue(getConfig),
        getLocalitiesUseCaseProvider.overrideWithValue(getLocalities),
        toggleLocalityUseCaseProvider.overrideWithValue(toggle),
        getCompanyProfilesUseCaseProvider.overrideWithValue(getCompanies),
        getFAQUseCaseProvider.overrideWithValue(getFaq),
        listingRepositoryProvider.overrideWithValue(listingRepo),
      ],
    );
    c2.listen(homeProvider, (_, _) {});
    await pumpEventQueue();
    expect(c2.read(homeProvider).faqData, isNull);
    expect(c2.read(homeProvider).error, isNull);
  });

  group('loadConfig', () {
    test('error sets error and not success', () async {
      when(
        () => getConfig(any()),
      ).thenAnswer((_) async => Left(Exception('cfg')));
      await n().loadConfig();
      expect(read().error, contains('cfg'));
      expect(read().isSuccess, isFalse);
      expect(read().config, isNull);
    });

    test('without localities component sets config only', () async {
      when(
        () => getConfig(any()),
      ).thenAnswer((_) async => Right(_config(withLocalities: false)));
      await n().loadConfig();
      expect(read().isSuccess, isTrue);
      expect(read().config, isNotNull);
      verifyNever(() => getLocalities(any()));
    });

    test('with localities fetches page 1 and seeds selection', () async {
      await n().loadConfig();
      await pumpEventQueue();
      expect(read().localityItems.length, 3);
      expect(read().selectedLocalityIds, {'1'});
      expect(read().selectedLocalities.map((e) => e.id), ['1']);
      expect(read().isLocalitySelected('1'), isTrue);
      expect(read().isLocalitySelected('2'), isFalse);
      expect(read().isSuccess, isTrue);
      final p =
          verify(() => getLocalities(captureAny())).captured.single
              as GetLocalitiesParams;
      expect(p.filter.page, 1);
      expect(p.filter.limit, 10);
    });

    test('locality fetch error still marks success with empty list', () async {
      when(
        () => getLocalities(any()),
      ).thenAnswer((_) async => Left(Exception('l')));
      await n().loadConfig();
      await pumpEventQueue();
      expect(read().isSuccess, isTrue);
      expect(read().localityItems, isEmpty);
      expect(read().config, isNotNull);
    });

    test('preserveLocalitySelection keeps in-memory ids', () async {
      await n().loadConfig();
      await pumpEventQueue();
      n().toggleLocalitySelection('2');
      await pumpEventQueue();
      // server still reports only '1' but the local selection wins on refresh
      expect(read().selectedLocalityIds, {'1', '2'});
    });

    test('job matching slider triggers company profile load', () async {
      when(() => getConfig(any())).thenAnswer(
        (_) async => Right(
          _config(
            withLocalities: false,
            slider: ContentSliderConfig(
              action: ActionResponseModel(target: 'feature_job_matching'),
            ),
          ),
        ),
      );
      await n().loadConfig();
      await pumpEventQueue();
      expect(read().companyProfiles.single.id, 'c1');
      expect(read().isLoadingCompanyProfiles, isFalse);
    });

    test('does not refetch localities when user is past page 1', () async {
      when(
        () => getLocalities(any()),
      ).thenAnswer((_) async => Right(_locResp(['1'], hasNext: true)));
      await n().loadConfig();
      await pumpEventQueue();
      await n().loadMoreLocalities();
      expect(read().localityPage, 2);
      clearInteractions(getLocalities);
      await n().loadConfig();
      await pumpEventQueue();
      verifyNever(() => getLocalities(any()));
      expect(read().localityPage, 2);
    });
  });

  group('pagination', () {
    test(
      'loadMoreLocalities appends, marks selection, advances page',
      () async {
        var call = 0;
        when(() => getLocalities(any())).thenAnswer((_) async {
          call++;
          return Right(
            call == 1
                ? _locResp(['1'], selected: ['1'], hasNext: true)
                : _locResp(['1b', '2'], hasNext: false),
          );
        });
        await n().loadConfig();
        await pumpEventQueue();
        await n().loadMoreLocalities();
        expect(read().localityItems.map((e) => e.id), ['1', '1b', '2']);
        expect(read().localityPage, 2);
        expect(read().localityHasNextPage, isFalse);
        expect(read().isLoadingMoreLocalities, isFalse);
      },
    );

    test('loadMoreLocalities no-op without next page', () async {
      await n().loadMoreLocalities();
      verifyNever(() => getLocalities(any()));
    });

    test('loadMoreLocalities error resets loading flag', () async {
      var call = 0;
      when(() => getLocalities(any())).thenAnswer((_) async {
        call++;
        return call == 1
            ? Right(_locResp(['1'], hasNext: true))
            : Left(Exception('e'));
      });
      await n().loadConfig();
      await pumpEventQueue();
      await n().loadMoreLocalities();
      expect(read().isLoadingMoreLocalities, isFalse);
      expect(read().localityPage, 1);
      expect(read().localityItems.length, 1);
    });

    test('loadAllLocalitiesForFilter uses limit 100', () async {
      await n().loadAllLocalitiesForFilter();
      expect(read().filterLocalityItems.length, 3);
      expect(read().isLoadingFilterLocalities, isFalse);
      final p =
          verify(() => getLocalities(captureAny())).captured.single
              as GetLocalitiesParams;
      expect(p.filter.limit, 100);
    });

    test('loadAllLocalitiesForFilter error', () async {
      when(
        () => getLocalities(any()),
      ).thenAnswer((_) async => Left(Exception('e')));
      await n().loadAllLocalitiesForFilter();
      expect(read().filterLocalityItems, isEmpty);
      expect(read().isLoadingFilterLocalities, isFalse);
    });
  });

  group('locality selection', () {
    Future<void> load({int max = 3}) async {
      when(
        () => getConfig(any()),
      ).thenAnswer((_) async => Right(_config(max: max)));
      await n().loadConfig();
      await pumpEventQueue();
    }

    test(
      'select adds id, syncs API, bumps version, refreshes config',
      () async {
        await load();
        final before = read().localityToggleVersion;
        clearInteractions(getConfig);
        expect(n().toggleLocalitySelection('2'), isTrue);
        expect(read().selectedLocalityIds, {'1', '2'});
        await pumpEventQueue();
        final p =
            verify(() => toggle(captureAny())).captured.single
                as ToggleLocalityParams;
        expect(p.localityIds.toSet(), {'1', '2'});
        expect(read().localityToggleVersion, before + 1);
        verify(() => getConfig(any())).called(1);
      },
    );

    test('deselect removes id', () async {
      await load();
      expect(n().toggleLocalitySelection('1'), isTrue);
      expect(read().selectedLocalityIds, isEmpty);
      await pumpEventQueue();
    });

    test('max reached returns false and does not call API', () async {
      await load(max: 1 + 1);
      n().toggleLocalitySelection('2');
      await pumpEventQueue();
      clearInteractions(toggle);
      expect(n().toggleLocalitySelection('3'), isFalse);
      expect(read().selectedLocalityIds, {'1', '2'});
      verifyNever(() => toggle(any()));
    });

    test('max 1 swaps selection', () async {
      await load(max: 1);
      expect(n().toggleLocalitySelection('2'), isTrue);
      expect(read().selectedLocalityIds, {'2'});
      await pumpEventQueue();
    });

    test('API failure sets error and does not bump version', () async {
      await load();
      when(() => toggle(any())).thenAnswer((_) async => Left(Exception('srv')));
      final before = read().localityToggleVersion;
      n().toggleLocalitySelection('2');
      await pumpEventQueue();
      expect(read().error, contains('srv'));
      expect(read().localityToggleVersion, before);
    });

    test('success=false uses message as error', () async {
      await load();
      when(() => toggle(any())).thenAnswer(
        (_) async => Right(
          UpdateLocalitySelectionResponseModel(
            success: false,
            message: 'denied',
          ),
        ),
      );
      n().toggleLocalitySelection('2');
      await pumpEventQueue();
      expect(read().error, 'denied');
    });

    test('thrown exception sets error', () async {
      await load();
      when(() => toggle(any())).thenThrow(StateError('kaboom'));
      n().toggleLocalitySelection('2');
      await pumpEventQueue();
      expect(read().error, contains('kaboom'));
    });

    test('setSelectedLocalities caps at max', () async {
      await load(max: 2);
      n().setSelectedLocalities([_loc('a'), _loc('b'), _loc('c')]);
      expect(read().selectedLocalityIds, {'a', 'b'});
      await pumpEventQueue();
      verify(() => toggle(any())).called(1);
    });

    test('clearLocalitySelection empties and syncs', () async {
      await load();
      n().clearLocalitySelection();
      expect(read().selectedLocalityIds, isEmpty);
      await pumpEventQueue();
      final p =
          verify(() => toggle(captureAny())).captured.single
              as ToggleLocalityParams;
      expect(p.localityIds, isEmpty);
    });

    test('toggle refreshes listing providers for category slider', () async {
      when(() => getConfig(any())).thenAnswer(
        (_) async => Right(
          _config(
            slider: ContentSliderConfig(
              action: ActionResponseModel(
                type: 'category',
                target: 'category',
                config: ConfigResponseModel(category: 'events'),
              ),
            ),
          ),
        ),
      );
      await n().loadConfig();
      await pumpEventQueue();
      clearInteractions(listingRepo);
      n().toggleLocalitySelection('2');
      await pumpEventQueue();
      final f = verify(() => listingRepo.getListings(captureAny())).captured;
      expect(
        f.any((e) => (e as ListingFilterModel).categorySlug == 'events'),
        isTrue,
      );
    });
  });

  group('company profiles', () {
    test('success', () async {
      await n().loadCompanyProfiles(page: 2, limit: 5);
      expect(read().companyProfiles.length, 1);
      expect(read().isLoadingCompanyProfiles, isFalse);
      final p =
          verify(() => getCompanies(captureAny())).captured.single
              as GetCompanyProfilesParams;
      expect(p.page, 2);
      expect(p.limit, 5);
    });

    test(
      'error then success: error is never cleared (current behaviour)',
      () async {
        when(
          () => getCompanies(any()),
        ).thenAnswer((_) async => Left(Exception('cp')));
        await n().loadCompanyProfiles();
        expect(read().companyProfilesError, contains('cp'));
        expect(read().isLoadingCompanyProfiles, isFalse);
        when(
          () => getCompanies(any()),
        ).thenAnswer((_) async => Right([CompanyProfileModel(id: 'z')]));
        await n().loadCompanyProfiles();
        expect(read().companyProfiles.single.id, 'z');
        // HomeState.copyWith(companyProfilesError: null) keeps the old error.
        expect(read().companyProfilesError, contains('cp'));
      },
    );
  });

  group('refresh', () {
    test('reloads config and resets locality page when asked', () async {
      await n().refresh(resetLocality: true);
      await pumpEventQueue();
      expect(read().localityPage, 1);
      expect(read().config, isNotNull);
      verify(() => getConfig(any())).called(1);
    });

    test('refreshes feed listing provider with no category', () async {
      when(() => getConfig(any())).thenAnswer(
        (_) async =>
            Right(_config(withLocalities: false, feed: ContentFeedConfig())),
      );
      await n().refresh();
      await pumpEventQueue();
      verify(
        () => listingRepo.getListings(any()),
      ).called(greaterThanOrEqualTo(1));
    });

    test('feed with inline items does not touch listing provider', () async {
      when(() => getConfig(any())).thenAnswer(
        (_) async => Right(
          _config(
            withLocalities: false,
            feed: ContentFeedConfig(
              items: [const TemplateBActionItem(id: 'a')],
            ),
          ),
        ),
      );
      await n().refresh();
      await pumpEventQueue();
      verifyNever(() => listingRepo.getListings(any()));
    });
  });

  group('HomeState', () {
    test('defaults', () {
      final s = HomeState();
      expect(s.localityPage, 1);
      expect(s.selectedLocalities, isEmpty);
      expect(s.localityToggleVersion, 0);
    });

    test('copyWith keeps unspecified', () {
      final s = HomeState(localityPage: 3).copyWith(isLoading: true);
      expect(s.localityPage, 3);
      expect(s.isLoading, isTrue);
    });
  });

  group('BannerCarouselNotifier', () {
    test('page and card heights', () {
      final sub = c.listen(bannerCarouselProvider, (_, _) {});
      expect(sub.read().currentPage, 0);
      c.read(bannerCarouselProvider.notifier).setCurrentPage(2);
      expect(sub.read().currentPage, 2);
      c.read(bannerCarouselProvider.notifier).setCardHeight(1, 120);
      expect(sub.read().cardHeights, {1: 120.0});
      final same = sub.read();
      c.read(bannerCarouselProvider.notifier).setCardHeight(1, 120);
      expect(
        identical(sub.read(), same),
        isTrue,
        reason: 'no-op on same height',
      );
    });

    test('state copyWith', () {
      const s = BannerCarouselState(currentPage: 1, cardHeights: {0: 1});
      expect(s.copyWith().cardHeights, {0: 1});
      expect(s.copyWith(currentPage: 4).currentPage, 4);
    });
  });
}
