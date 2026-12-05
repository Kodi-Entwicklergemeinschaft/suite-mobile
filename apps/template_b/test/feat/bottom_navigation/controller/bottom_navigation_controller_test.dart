import 'package:common_components/common_components.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_b/feat/bottom_navigation/domain/usecase/bottom_navigation_usecase.dart';
import 'package:template_b/feat/bottom_navigation/model/request_model/bottom_navigation_config_request_model.dart';
import 'package:template_b/feat/bottom_navigation/model/response_model/bottom_navigation_config_response_model.dart';
import 'package:template_b/feat/bottom_navigation/presentation/auth_required_nav_screen.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

import '../../../helpers/profile_prefs.dart';
import '../../../helpers/provider_container.dart';

class _MockUsecase extends Mock implements BottomNavigationUsecase {}

BottomNavItemModel _item(
  String slug, {
  String? type,
  String? target,
  String? label,
  String? nickname,
  bool? requireLogin,
}) => BottomNavItemModel(
  id: slug,
  slug: slug,
  label: label ?? slug,
  nickname: nickname,
  iconUrl: 'http://icon/$slug.svg',
  action: ActionResponseModel(
    type: type,
    target: target,
    config: requireLogin == null
        ? null
        : (ConfigResponseModel()..requireLogin = requireLogin),
  ),
);

void main() {
  late _MockUsecase usecase;
  late MockAnalyticsService analytics;

  setUpAll(() {
    registerFallbackValue(BottomNavigationConfigRequestModel());
  });

  setUp(() {
    usecase = _MockUsecase();
    analytics = MockAnalyticsService();
    when(() => analytics.ignoreScreenViewsFromRebuild(any())).thenReturn(null);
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
    c.listen(authStateProvider, (_, _) {});
    return c;
  }

  void stub(List<BottomNavItemModel> items) {
    when(() => usecase.call(any())).thenAnswer(
      (_) async => Right(BottomNavigationConfigResponseModel(data: items)),
    );
  }

  test('initial state is loading with no screens', () async {
    final c = await build();
    final s = c.read(bottomNavigationProvider);
    expect(s.isLoading, true);
    expect(s.selectedIndex, 0);
    expect(s.screen, isEmpty);
    expect(s.bottomNavBarModel, isNull);
  });

  test('loadConfig success builds nav bar model and screens', () async {
    stub([
      _item('browser', type: 'url_browser', nickname: ' Nick ', label: 'Lbl'),
      _item('protected', type: 'feature', target: 'x', requireLogin: true),
      _item('other', type: 'url_browser', label: 'Other'),
    ]);
    final c = await build();
    final states = <bool>[];
    c.listen(bottomNavigationProvider, (_, n) => states.add(n.isLoading));
    await c.read(bottomNavigationProvider.notifier).loadConfig();
    final s = c.read(bottomNavigationProvider);
    expect(states, containsAllInOrder([false]));
    expect(s.isLoading, false);
    expect(s.screen, hasLength(3));
    expect(s.screen[0], isA<Container>());
    expect(s.screen[1], isA<AuthRequiredNavScreen>());
    // nickname (trimmed) wins over label; label used when nickname blank/null
    final items = s.bottomNavBarModel!.items;
    expect(items.map((e) => e.label), ['Nick', 'protected', 'Other']);
    expect(items.first.iconUrl, 'http://icon/browser.svg');
    expect(s.bottomNavigationConfigResponseModel?.data, hasLength(3));
  });

  test('requireLogin tab is a real screen once logged in', () async {
    stub([_item('p', type: 'url_browser', requireLogin: true)]);
    final c = await build(loggedIn: true);
    await c.read(bottomNavigationProvider.notifier).loadConfig();
    expect(
      c.read(bottomNavigationProvider).screen.single,
      isNot(isA<AuthRequiredNavScreen>()),
    );
  });

  test('loadConfig Left leaves state un-loaded without screens', () async {
    when(
      () => usecase.call(any()),
    ).thenAnswer((_) async => Left(Exception('offline')));
    final c = await build();
    await c.read(bottomNavigationProvider.notifier).loadConfig();
    final s = c.read(bottomNavigationProvider);
    // NOTE: isLoading stays true on a Left result (see report).
    expect(s.isLoading, true);
    expect(s.screen, isEmpty);
  });

  test('loadConfig exception resets isLoading', () async {
    when(() => usecase.call(any())).thenThrow(StateError('x'));
    final c = await build();
    await c.read(bottomNavigationProvider.notifier).loadConfig();
    expect(c.read(bottomNavigationProvider).isLoading, false);
  });

  test('empty data list yields empty screens/items', () async {
    stub([]);
    final c = await build();
    await c.read(bottomNavigationProvider.notifier).loadConfig();
    final s = c.read(bottomNavigationProvider);
    expect(s.screen, isEmpty);
    expect(s.bottomNavBarModel!.items, isEmpty);
  });

  test('setSelectedIndex and setSelectedIndexBySlug', () async {
    stub([
      _item('a', type: 'url_browser', target: 'ta'),
      _item('b', type: 'url_browser', target: 'tb'),
    ]);
    final c = await build();
    final n = c.read(bottomNavigationProvider.notifier);
    n.setSelectedIndexBySlug('tb'); // no config yet: no-op
    expect(c.read(bottomNavigationProvider).selectedIndex, 0);
    await n.loadConfig();
    n.setSelectedIndex(1);
    expect(c.read(bottomNavigationProvider).selectedIndex, 1);
    n.setSelectedIndexBySlug('ta');
    expect(c.read(bottomNavigationProvider).selectedIndex, 0);
    n.setSelectedIndexBySlug('tb');
    expect(c.read(bottomNavigationProvider).selectedIndex, 1);
    n.setSelectedIndexBySlug('missing');
    expect(c.read(bottomNavigationProvider).selectedIndex, 0);
  });

  test('refreshIndexedStack swaps key and mutes screen views', () async {
    stub([_item('a', type: 'url_browser')]);
    final c = await build();
    final n = c.read(bottomNavigationProvider.notifier);
    await n.loadConfig();
    final before = c.read(bottomNavigationProvider).indexedStackKey;
    n.refreshIndexedStack();
    expect(c.read(bottomNavigationProvider).indexedStackKey, isNot(before));
    verify(() => analytics.ignoreScreenViewsFromRebuild(1)).called(1);
  });

  test(
    'restoreScreens rebuilds from cached config; no-op without it',
    () async {
      final c = await build();
      final n = c.read(bottomNavigationProvider.notifier);
      n.restoreScreens();
      expect(c.read(bottomNavigationProvider).screen, isEmpty);
      stub([_item('a', type: 'url_browser'), _item('b', type: 'url_browser')]);
      await n.loadConfig();
      n.restoreScreens();
      expect(c.read(bottomNavigationProvider).screen, hasLength(2));
    },
  );

  test(
    'activateWebViewScreen ignores bad index and non-webview tabs',
    () async {
      stub([_item('a', type: 'url_browser')]);
      final c = await build();
      final n = c.read(bottomNavigationProvider.notifier);
      n.activateWebViewScreen(0); // no config
      await n.loadConfig();
      final before = c.read(bottomNavigationProvider).screen;
      n.activateWebViewScreen(5);
      n.activateWebViewScreen(0);
      expect(c.read(bottomNavigationProvider).screen, same(before));
    },
  );

  test('deactivateWebViewScreens keeps non-webview screens', () async {
    stub([_item('a', type: 'url_browser')]);
    final c = await build();
    final n = c.read(bottomNavigationProvider.notifier);
    await n.loadConfig();
    n.deactivateWebViewScreens();
    n.reloadWebViewScreens();
    n.clearWebViewScreens();
    expect(c.read(bottomNavigationProvider).screen, hasLength(1));
  });
}
