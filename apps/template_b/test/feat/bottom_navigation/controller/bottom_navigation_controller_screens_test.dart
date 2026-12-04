import 'package:common_components/common_components.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_b/feat/bottom_navigation/domain/usecase/bottom_navigation_usecase.dart';
import 'package:template_b/feat/bottom_navigation/model/request_model/bottom_navigation_config_request_model.dart';
import 'package:template_b/feat/bottom_navigation/model/response_model/bottom_navigation_config_response_model.dart';
import 'package:template_b/feat/bottom_navigation/presentation/auth_required_nav_screen.dart';
import 'package:template_b/feat/fav/presentation/fav_screen.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_screen.dart';
import 'package:template_b/feat/profile/presentation/screens/my_profile_screen.dart';
import 'package:template_b/feat/services/presentation/services_screen.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';
import 'package:template_b/feat/sub_service/presentation/sub_service_screen.dart';
import 'package:template_b/feat/template_app_bar_builder/template_app_bar_builder.dart';

import '../../../helpers/home_nav_fakes.dart';
import '../../../helpers/profile_prefs.dart';
import '../../../helpers/provider_container.dart';
import '../../../helpers/screen_harness.dart';

class _MockUsecase extends Mock implements BottomNavigationUsecase {}

BottomNavItemModel _item(
  String slug, {
  String? type,
  String? target,
  String? nickname,
  String? variant,
  ConfigResponseModel? config,
}) => BottomNavItemModel(
  id: slug,
  slug: slug,
  label: 'Label $slug',
  nickname: nickname,
  iconUrl: 'http://icon/$slug.png',
  action: ActionResponseModel(
    type: type,
    target: target,
    variant: variant,
    config: config,
  ),
);

void main() {
  late _MockUsecase usecase;
  late RecordingAnalytics analytics;

  setUpAll(() async {
    await initScreenHarness();
    registerFallbackValue(BottomNavigationConfigRequestModel());
  });

  setUp(() {
    usecase = _MockUsecase();
    analytics = RecordingAnalytics();
  });

  Future<ProviderContainer> build({bool loggedIn = false}) async {
    final prefs = await makeFakePrefs({StorageKeys.authIsLoggedIn: loggedIn});
    final c = makeContainer(
      overrides: [
        bottomNavigationUsecaseProvider.overrideWithValue(usecase),
        preferenceManagerProvider.overrideWithValue(prefs),
        analyticsServiceProvider.overrideWithValue(analytics),
      ],
    );
    c.listen(bottomNavigationProvider, (_, _) {});
    return c;
  }

  Future<List<Widget>> load(
    ProviderContainer c,
    List<BottomNavItemModel> items,
  ) async {
    when(() => usecase.call(any())).thenAnswer(
      (_) async => Right(BottomNavigationConfigResponseModel(data: items)),
    );
    await c.read(bottomNavigationProvider.notifier).loadConfig();
    return c.read(bottomNavigationProvider).screen;
  }

  testWidgets('maps every action kind to its screen type', (t) async {
    // initialises the `.tr` singleton used by the fallback screen
    await t.pumpScreen(const SizedBox());
    final c = await build();
    final screens = await load(c, [
      _item(
        'web',
        type: 'url_webview',
        config: ConfigResponseModel()..url = 'http://x',
      ),
      _item('cat', type: 'feature', target: 'category'),
      _item('fav', type: 'feature', target: 'favourites', nickname: 'Mine'),
      _item(
        'svc',
        type: 'feature',
        target: 'services',
        config: ConfigResponseModel()
          ..showBgImage = true
          ..serviceHubLightBGImage = 'l'
          ..serviceHubDarkBGImage = 'd',
      ),
      _item(
        'prof',
        type: 'feature',
        target: 'profile',
        config: ConfigResponseModel()..showBgImage = true,
      ),
      _item(
        'hub',
        type: 'service_hub',
        config: ConfigResponseModel()
          ..children = [ServiceResponseModel(id: '1')],
      ),
      _item('hub2', type: 'service_hub'),
      _item(
        'link',
        type: 'linkhub',
        variant: 'accordion',
        config: ConfigResponseModel(),
      ),
      _item('reg', type: 'feature', target: 'parking', nickname: 'Park'),
      _item('unknown', type: 'feature', target: 'nope'),
      BottomNavItemModel(id: 'noaction', slug: 'noaction'),
    ]);

    expect(screens[0], isA<CommonWebViewWidget>());
    expect(screens[1], isA<ListingScreen>());
    final listing = (screens[1] as ListingScreen).params!;
    expect(listing.categorySlug, 'cat');
    expect(listing.isBottomBar, isTrue);
    expect(listing.showBackButton, isFalse);
    expect(screens[2], isA<FavScreen>());
    expect(screens[3], isA<ServiceScreen>());
    final svc = (screens[3] as ServiceScreen).params;
    expect(svc.isBottomBarTab, isTrue);
    expect(svc.showBgImage, isTrue);
    expect(svc.lightBgImage, 'l');
    expect(svc.darkBgImage, 'd');
    expect(screens[4], isA<MyProfileScreen>());
    expect(screens[5], isA<SubServiceScreen>());
    expect((screens[5] as SubServiceScreen).params.services, hasLength(1));
    expect(screens[6], isA<SubServiceScreen>());
    expect((screens[6] as SubServiceScreen).params.services, isEmpty);
    expect(screens[7], isA<CommonLinkhubScreen>());
    expect(screens[8], isA<NavTabTitleScope>());
    expect((screens[8] as NavTabTitleScope).title, 'Park');
    expect(screens[9], isA<Center>());
    expect(screens[10], isA<Center>());
  });

  test('webview tabs: activation, login gate and deactivation', () async {
    final c = await build(loggedIn: true);
    final n = c.read(bottomNavigationProvider.notifier);
    await load(c, [
      _item('a', type: 'url_browser'),
      _item(
        'w',
        type: 'url_webview',
        config: ConfigResponseModel()
          ..url = 'http://w'
          ..requireLogin = true,
      ),
      _item(
        'w2',
        type: 'url_webview',
        config: ConfigResponseModel()..url = 'http://w2',
      ),
    ]);
    var screens = c.read(bottomNavigationProvider).screen;
    // logged in + requireLogin -> real webview built eagerly, not "active"
    expect(screens[1], isA<CommonWebViewWidget>());
    expect(screens[2], isA<CommonWebViewWidget>());

    n.deactivateWebViewScreens();
    screens = c.read(bottomNavigationProvider).screen;
    expect(screens[0], isA<Container>());
    expect(screens[1], isA<Container>());
    expect(screens[2], isA<Container>());

    // activate rebuilds a fresh webview, and is idempotent once live
    n.activateWebViewScreen(1);
    final live = c.read(bottomNavigationProvider).screen[1];
    expect(live, isA<CommonWebViewWidget>());
    n.activateWebViewScreen(1);
    expect(c.read(bottomNavigationProvider).screen[1], same(live));

    // clearActive empties the active set; restoreScreens regenerates all
    // screens from the cached config (webviews come back as real widgets)
    n.deactivateWebViewScreens(clearActive: true);
    n.restoreScreens();
    expect(
      c.read(bottomNavigationProvider).screen[1],
      isA<CommonWebViewWidget>(),
    );
    n.reloadWebViewScreens();
    expect(c.read(bottomNavigationProvider).screen[1], isA<Container>());
  });

  test('guest + requireLogin yields auth screen for any action type', () async {
    final c = await build();
    final screens = await load(c, [
      _item(
        'w',
        type: 'url_webview',
        config: ConfigResponseModel()..requireLogin = true,
      ),
      _item(
        'f',
        type: 'feature',
        target: 'favourites',
        config: ConfigResponseModel()..requireLogin = true,
      ),
    ]);
    expect(screens.every((s) => s is AuthRequiredNavScreen), isTrue);
  });

  test(
    'registerFcmTokenAfterAuth is a no-op when notifications are off',
    () async {
      final c = await build();
      c.read(bottomNavigationProvider.notifier).registerFcmTokenAfterAuth();
      expect(c.read(bottomNavigationProvider).screen, isEmpty);
    },
  );
}
