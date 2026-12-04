import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/analytics_config/data/datasources/analytics_config_remote_datasource.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/core/utils/config_mode.dart';
import 'package:template_b/core/utils/offline_api_blocker.dart';
import 'package:template_b/core/utils/offline_demo_store.dart';
import 'package:network/network.dart'
    show BaseOptions, Dio, DioException, DioExceptionType;
import 'package:template_b/feat/auth/service/auth_service.dart';
import 'package:template_b/feat/bottom_navigation/data/service/bottom_navigation_service.dart';
import 'package:template_b/feat/bottom_navigation/model/request_model/bottom_navigation_config_request_model.dart';
import 'package:template_b/feat/dashbboard/data/service/dashboard_service.dart';
import 'package:template_b/feat/dashbboard/model/request/dashboard_config_request_model.dart';
import 'package:template_b/feat/fav/data/service/fav_service.dart';
import 'package:template_b/feat/home/data/models/get_localities_filter_model.dart';
import 'package:template_b/feat/home/data/models/update_locality_selection_model.dart';
import 'package:template_b/feat/home/service/home_service.dart';
import 'package:template_b/feat/legal/constant/legal_type.dart';
import 'package:template_b/feat/legal/data/service/legal_service.dart';
import 'package:template_b/feat/legal/model/request/legal_request_model.dart';
import 'package:template_b/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_b/feat/listing/data/repositories/listing_repository_impl.dart';
import 'package:template_b/feat/listing_filters/data/repositories/listing_filters_repository_impl.dart';
import 'package:template_b/feat/parking/data/service/parking_service.dart';
import 'package:template_b/feat/profile/data/repositories/profile_repository_impl.dart';
import 'package:template_b/feat/profile/service/profile_service.dart';
import 'package:template_b/feat/services/data/service/service.dart';
import 'package:template_b/feat/services/model/request/get_service_config_request_model.dart';
import 'package:template_b/theme_config/data/datasources/theme_remote_datasource.dart';

import '../helpers/core_auth_helpers.dart';
import '../helpers/mocks.dart';

/// Offline/demo mode: with a `YOUR_...` placeholder BASE_URL every data
/// source answers from the bundled `assets/config/*.json` files or local
/// stubs, and never touches the API helper.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockApiHelper api;

  setUp(() {
    dotenv.loadFromString(envString: 'BASE_URL=YOUR_BASE_URL');
    OfflineDemoStore.favouriteListingIds.clear();
    OfflineDemoStore.pollVotes.clear();
    OfflineDemoStore.profileChanges.clear();
    api = MockApiHelper();
  });

  tearDown(() {
    verifyZeroInteractions(api);
    // Back to the live default used by the rest of the suite.
    dotenv.loadFromString(envString: 'BASE_URL=https://api.example.com');
  });

  group('isLiveMode', () {
    test('placeholder and empty BASE_URL mean offline', () {
      expect(isLiveMode, isFalse);
      dotenv.loadFromString(envString: 'BASE_URL=');
      expect(isLiveMode, isFalse);
    });

    test('a real BASE_URL means live', () {
      dotenv.loadFromString(envString: 'BASE_URL=https://api.example.com');
      expect(isLiveMode, isTrue);
    });
  });

  group('OfflineApiBlocker', () {
    test('rejects every request in offline mode before it is sent', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..interceptors.add(OfflineApiBlocker());
      await expectLater(
        dio.get('/api/anything'),
        throwsA(
          isA<DioException>().having(
            (e) => e.type,
            'type',
            DioExceptionType.cancel,
          ),
        ),
      );
    });
  });

  group('bundled config (also used in live mode)', () {
    test('theme', () async {
      final r = await ThemeRemoteDataSourceImpl(api).fetchThemeConfig();
      expect(r.getOrElse(() => throw 'Left').data, isNotNull);
    });

    test('bottom navigation', () async {
      final r = await BottomNavigationService(
        apiHelper: api,
      ).getBottomNavigationConfig(BottomNavigationConfigRequestModel());
      expect(r.getOrElse(() => throw 'Left').data, isNotEmpty);
    });

    test('dashboard', () async {
      final r = await DashboardService(
        apiHelper: api,
      ).getDashBoardConfig(DashboardConfigRequestModel());
      expect(r.isRight(), isTrue);
    });

    test('legal includes the accessibility link', () async {
      final r = await LegalService(
        apiHelper: api,
      ).getLegalConfig(LegalRequestModel(legalType: LegalType.privacyPolicy));
      final keys = r.getOrElse(() => throw 'Left').data!.map((e) => e.key);
      expect(keys, contains('accessibility'));
    });

    test('services', () async {
      final r = await Service(
        apiHelper: api,
      ).getServiceConfig(GetServiceConfigRequestModel());
      expect(r.isRight(), isTrue);
    });

    test('homepage and companies', () async {
      final home = HomeService(apiHelper: api);
      expect((await home.getHomeConfig()).isRight(), isTrue);
      expect(
        (await home.getCompanyProfiles()).getOrElse(() => throw 'Left'),
        isNotEmpty,
      );
    });

    test('FAQ', () async {
      final r = await ProfileService(apiHelper: api).getFAQ();
      expect(r.isRight(), isTrue);
    });
  });

  group('localities', () {
    test('load from the bundled file and remember the selection', () async {
      final home = HomeService(apiHelper: api);
      final all = (await home.getLocalities(
        GetLocalitiesFilterModel(),
      )).getOrElse(() => throw 'Left');
      expect(all.items, hasLength(5));
      expect(all.items.any((l) => l.isSelected), isFalse);

      final picked = all.items.first.id;
      final saved = await home.updateLocalitySelection(
        UpdateLocalitySelectionModel(localities: [picked]),
      );
      expect(saved.getOrElse(() => throw 'Left').success, isTrue);

      final again = (await home.getLocalities(
        GetLocalitiesFilterModel(),
      )).getOrElse(() => throw 'Left');
      expect(again.userSelectedLocalityIds, [picked]);
      expect(again.items.firstWhere((l) => l.id == picked).isSelected, isTrue);

      await home.updateLocalitySelection(
        UpdateLocalitySelectionModel(localities: []),
      );
    });
  });

  group('listings, favourites and polls', () {
    test('listings are one page of bundled news', () async {
      final repo = ListingRepositoryImpl(api);
      final page1 = (await repo.getListings(
        ListingFilterModel(),
      )).getOrElse(() => throw 'Left');
      expect(page1.items, hasLength(5));
      expect(page1.hasNextPage, isFalse);

      final page2 = (await repo.getListings(
        ListingFilterModel(page: 2),
      )).getOrElse(() => throw 'Left');
      expect(page2.items, isEmpty);
    });

    test('search filters the bundled listings', () async {
      final r = (await ListingRepositoryImpl(api).getListings(
        ListingFilterModel(search: 'no such text'),
      )).getOrElse(() => throw 'Left');
      expect(r.items, isEmpty);
    });

    test('favourites are kept for the session', () async {
      final repo = ListingRepositoryImpl(api);
      final fav = FavService(apiHelper: api);
      final id = (await repo.getListings(
        ListingFilterModel(),
      )).getOrElse(() => throw 'Left').items!.first.id!;

      await fav.addFavourite(id);

      final favs = (await fav.getFavourites()).getOrElse(() => throw 'Left');
      expect(favs.items!.map((l) => l.id), [id]);

      final onlyFavs = (await repo.getListings(
        ListingFilterModel(extraQueryParams: {'favoritesOnly': 'true'}),
      )).getOrElse(() => throw 'Left');
      expect(onlyFavs.items!.single.isFavorite, isTrue);

      await fav.removeFavourite(id);
      final none = (await fav.getFavourites()).getOrElse(() => throw 'Left');
      expect(none.items, isEmpty);
    });

    test('every bundled news item opens with a body', () async {
      final repo = ListingRepositoryImpl(api);
      final items = (await repo.getListings(
        ListingFilterModel(),
      )).getOrElse(() => throw 'Left').items!;
      for (final item in items) {
        final detail = (await repo.getListingById(
          item.id!,
        )).getOrElse(() => throw 'Left');
        expect(detail.content, isNotEmpty, reason: item.id);
      }
    });

    test(
      'a poll vote is applied to the listing and can be retracted',
      () async {
        final repo = ListingRepositoryImpl(api);
        final listings = (await repo.getListings(
          ListingFilterModel(),
        )).getOrElse(() => throw 'Left').items!;
        final poll = listings.firstWhere(
          (l) => l.pollOptions?.isNotEmpty ?? false,
        );
        final option = poll.pollOptions!.first;

        await repo.castVote(poll.id!, option.id!);
        final voted = (await repo.getListingById(
          poll.id!,
        )).getOrElse(() => throw 'Left');
        final votedOption = voted.pollOptions!.first;
        expect(votedOption.votedByMe, isTrue);
        expect(votedOption.voteCount, (option.voteCount ?? 0) + 1);

        await repo.retractVote(poll.id!);
        final retracted = (await repo.getListingById(
          poll.id!,
        )).getOrElse(() => throw 'Left');
        expect(retracted.pollOptions!.first.votedByMe, isFalse);
      },
    );
  });

  group('other features', () {
    test('parking spaces come from the bundled file', () async {
      final r = await ParkingService(api).getParkingSpaces();
      expect(r.getOrElse(() => throw 'Left'), hasLength(5));
    });

    test('listing filters come from the bundled file', () async {
      final r = await ListingFiltersRepositoryImpl(
        api,
      ).getListingPageFilters(categorySlug: 'news');
      expect(r.getOrElse(() => throw 'Left').filters, isNotEmpty);
    });

    test('analytics stays disabled (no config)', () async {
      final r = await AnalyticsConfigRemoteDataSourceImpl(
        api,
      ).fetchAnalyticsConfig();
      expect(r.getOrElse(() => throw 'Left').data, isNull);
    });

    test('profile and preferences use local demo data', () async {
      final profile = ProfileService(apiHelper: api);
      final me = (await profile.getProfile()).getOrElse(() => throw 'Left');
      expect(me.displayName, 'Max Mustermann');
      final langs = (await profile.getCityLanguages()).getOrElse(
        () => throw 'Left',
      );
      expect(langs.enabledLanguages, ['de', 'en']);
      final saved = (await profile.saveNotificationPrefs(
        notificationsEnabled: true,
      )).getOrElse(() => throw 'Left');
      expect(saved.data?.notificationsEnabled, isTrue);
    });
  });

  group('edit profile', () {
    test('saving keeps the other fields and returns the changes', () async {
      final profile = ProfileService(apiHelper: api);
      final saved = (await profile.updateProfile({
        'firstName': 'Erika',
        'lastName': 'Muster',
        'website': 'https://example.org',
      })).getOrElse(() => throw 'Left');
      expect(saved.firstName, 'Erika');
      expect(saved.displayName, 'Erika Muster');
      expect(saved.website, 'https://example.org');
      expect(saved.email, 'user@example.com');
      expect(saved.username, 'demo_user');

      final again = (await profile.getProfile()).getOrElse(() => throw 'Left');
      expect(again.firstName, 'Erika');
    });
  });

  group('language (through the repository, as the screens use it)', () {
    late ProfileRepositoryImpl repo;

    setUp(() async {
      repo = ProfileRepositoryImpl(
        ProfileService(apiHelper: api),
        await buildAuthService(api: api),
      );
    });

    test('city languages are accepted (en/de)', () async {
      final r = await repo.getCityLanguages();
      expect(r.getOrElse(() => throw 'Left').enabledLanguages, ['de', 'en']);
    });

    test('language preference is accepted', () async {
      expect((await repo.getLanguagePreference()).isRight(), isTrue);
    });

    test('changing the language succeeds', () async {
      final r = await repo.updateLanguage('en');
      expect(r.getOrElse(() => throw 'Left').preferredLanguage, 'en');
    });
  });

  group('auth', () {
    test('login returns a local demo user', () async {
      final auth = await buildAuthService(api: api);
      final r = (await auth.login({
        'email': 'user@example.com',
        'password': 'x',
      })).getOrElse(() => throw 'Left');
      expect(r.user?.id, 'demo-user');
      expect(r.user?.role, UserRole.citizen);
    });

    test('email change succeeds without a backend', () async {
      final auth = await buildAuthService(api: api);
      final req = await auth.requestEmailChange({'newEmail': 'a@example.com'});
      final conf = await auth.confirmEmailChange({'code': '123456'});
      expect(req.getOrElse(() => throw 'Left').success, isTrue);
      expect(conf.getOrElse(() => throw 'Left').success, isTrue);
    });
  });
}

/// Keeps the AuthService construction in one place for these tests.
Future<AuthService> buildAuthService({required MockApiHelper api}) async =>
    AuthService(
      apiHelper: api,
      secureStorage: MockSecurePreferences(),
      sharedPreferences: await makeRealPrefs(),
    );
