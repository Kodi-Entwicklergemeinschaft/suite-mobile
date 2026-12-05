import 'dart:async';

import 'package:common_components/common_components.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/locale.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/analytics_config/data/models/analytics_config.dart';
import 'package:template_b/analytics_config/presentation/analytics_config_provider.dart';
import 'package:template_b/analytics_config/presentation/analytics_consent_provider.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_b/feat/bottom_navigation/domain/usecase/bottom_navigation_usecase.dart';
import 'package:template_b/feat/bottom_navigation/model/request_model/bottom_navigation_config_request_model.dart';
import 'package:template_b/feat/bottom_navigation/model/response_model/bottom_navigation_config_response_model.dart';
import 'package:template_b/feat/bottom_navigation/presentation/auth_required_nav_screen.dart';
import 'package:template_b/feat/bottom_navigation/presentation/bottom_navigation.dart';
import 'package:template_b/feat/bottom_navigation/presentation/dynamic_bottom_nav_bar.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';
import 'package:theme/theme.dart';

import '../../../helpers/home_nav_fakes.dart';
import '../../../helpers/screen_harness.dart';
import '../../../helpers/small_features_fakes.dart'
    show FakeAuthNotifier, FakeProfileNotifier;

class _MockUsecase extends Mock implements BottomNavigationUsecase {}

class _Auth extends FakeAuthNotifier {
  _Auth(super.initial);
  void set(bool v) => state = v;
}

class _Consent extends AnalyticsConsentNotifier {
  _Consent(this.initial);
  final bool? initial;
  final List<bool> granted = [];
  @override
  bool? build() => initial;
  @override
  Future<void> setConsent(bool g) async {
    granted.add(g);
    state = g;
  }
}

BottomNavItemModel _tab(
  String slug, {
  String type = 'feature',
  String? target,
  bool? requireLogin,
  String? url,
}) => BottomNavItemModel(
  id: slug,
  slug: slug,
  label: 'Tab $slug',
  iconUrl: 'http://img/$slug.png',
  action: ActionResponseModel(
    type: type,
    target: target ?? slug,
    config: ConfigResponseModel()
      ..requireLogin = requireLogin
      ..url = url,
  ),
);

void main() {
  late _MockUsecase usecase;
  late RecordingAnalytics analytics;
  late RecordingTemplateBHandler handler;
  late HomeNavFakeNotifier home;
  late _Auth auth;
  late _Consent consent;

  setUpAll(() async {
    await initScreenHarness();
    registerFallbackValue(BottomNavigationConfigRequestModel());
  });

  setUp(() {
    usecase = _MockUsecase();
    analytics = RecordingAnalytics();
    handler = RecordingTemplateBHandler();
    home = HomeNavFakeNotifier();
  });

  void stub(List<BottomNavItemModel>? items) {
    when(() => usecase.call(any())).thenAnswer(
      (_) async => Right(BottomNavigationConfigResponseModel(data: items)),
    );
  }

  List<Override> overrides({
    bool loggedIn = false,
    bool addListing = false,
    bool? consentDecision = true,
    bool analyticsEnabled = true,
  }) {
    auth = _Auth(loggedIn);
    consent = _Consent(consentDecision);
    return [
      bottomNavigationUsecaseProvider.overrideWithValue(usecase),
      authStateProvider.overrideWith(() => auth),
      analyticsConsentProvider.overrideWith(() => consent),
      analyticsConfigProvider.overrideWith(
        (ref) async => AnalyticsConfig(
          isEnabled: analyticsEnabled,
          matomoUrl: 'http://m',
          siteId: '1',
        ),
      ),
      analyticsServiceProvider.overrideWithValue(analytics),
      homeProvider.overrideWith(() => home),
      profileControllerProvider.overrideWith(() => FakeProfileNotifier()),
      localizationControllerProvider.overrideWith(
        (ref) => LocalizationController(),
      ),
      recordingHandlerOverride(handler),
      appThemeProvider.overrideWithValue(
        AppTheme(
          colors: AppColors.defaultColors,
          font: const AppFont(fontFamily: 'Roboto'),
          enableAddListing: addListing,
        ),
      ),
    ];
  }

  Future<GoRouter> pumpNav(
    WidgetTester t, {
    bool loggedIn = false,
    bool addListing = false,
    bool? consentDecision = true,
  }) async {
    final router = await t.pumpScreenNamed(
      const BottomNavigation(),
      overrides: overrides(
        loggedIn: loggedIn,
        addListing: addListing,
        consentDecision: consentDecision,
      ),
      namedRoutes: ['sign-in', 'add-listing'],
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 600)); // FAB scale-in
    return router;
  }

  ProviderContainer container(WidgetTester t) =>
      ProviderScope.containerOf(t.element(find.byType(BottomNavigation)));

  int selected(WidgetTester t) =>
      container(t).read(bottomNavigationProvider).selectedIndex;

  // NOTE: BottomNavigation keeps a process-wide "consent checked" flag, so the
  // consent dialog can only be exercised by the very first pump in this file.
  testWidgets('first launch shows analytics consent dialog; allow persists', (
    t,
  ) async {
    stub([_tab('a'), _tab('b')]);
    await pumpNav(t, consentDecision: null);
    await t.pumpAndSettle();
    expect(find.text('analytics_consent_title'), findsOneWidget);
    await t.tap(find.text('analytics_consent_allow'));
    await t.pumpAndSettle();
    expect(consent.granted, [true]);
    expect(find.text('analytics_consent_title'), findsNothing);
  });

  testWidgets('shows loader while config loads', (t) async {
    final c =
        Completer<Either<Exception, BottomNavigationConfigResponseModel>>();
    when(() => usecase.call(any())).thenAnswer((_) => c.future);
    await pumpNav(t);
    expect(find.byType(CommonCircularProgessIndicator), findsOneWidget);
    expect(find.byType(DynamicBottomNavBar), findsNothing);
    c.complete(Right(BottomNavigationConfigResponseModel(data: [_tab('a')])));
    await t.pump();
    await t.pump();
    expect(find.byType(DynamicBottomNavBar), findsOneWidget);
  });

  testWidgets('config without data shows no_configuration', (t) async {
    stub(null);
    await pumpNav(t);
    expect(find.text('no_configuration'), findsOneWidget);
    expect(find.byType(DynamicBottomNavBar), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets('renders tabs; tapping a tab switches and tracks analytics', (
    t,
  ) async {
    stub([_tab('a'), _tab('b'), _tab('cat', type: 'category', target: 'x')]);
    await pumpNav(t);
    expect(find.byType(DynamicBottomNavBar), findsOneWidget);
    expect(find.text('Tab a'), findsOneWidget);
    expect(find.text('comming_soon'), findsOneWidget);
    expect(selected(t), 0);

    await t.tap(find.text('Tab b'));
    await t.pump();
    expect(selected(t), 1);
    expect(analytics.screenViews, contains('bottom_navigation'));
    expect(
      analytics.events.map((e) => '${e.action}/${e.name}'),
      contains('bottom_tab_click/b'),
    );
    expect(analytics.events.where((e) => e.category == 'Category'), isEmpty);
    // re-tapping the same tab does not re-track
    final viewsBefore = analytics.screenViews.length;
    await t.tap(find.text('Tab b'));
    await t.pump();
    expect(analytics.screenViews.length, viewsBefore);
    expect(selected(t), 1);
  });

  testWidgets('category tab also fires the Category event', (t) async {
    stub([_tab('a'), _tab('cat', type: 'category', target: 'x')]);
    await pumpNav(t);
    await t.tap(find.text('Tab cat'));
    await t.pump();
    expect(selected(t), 1);
    final names = analytics.events.map((e) => '${e.category}/${e.name}');
    expect(names, containsAll(['navigation/cat', 'Category/cat']));
  });

  testWidgets('url_browser tab delegates to handler', (t) async {
    stub([_tab('a'), _tab('web', type: 'url_browser', url: 'http://x.y')]);
    await pumpNav(t);
    await t.tap(find.text('Tab web'));
    await t.pump();
    expect(handler.calls, hasLength(1));
    expect(handler.calls.single.data.type, 'url_browser');
    expect(selected(t), 0);
  });

  testWidgets('login-gated webview tab for guests selects auth screen', (
    t,
  ) async {
    stub([
      _tab('a'),
      _tab('w', type: 'url_webview', requireLogin: true, url: 'http://x.y'),
    ]);
    await pumpNav(t);
    await t.tap(find.text('Tab w'));
    await t.pump();
    expect(selected(t), 1);
    expect(find.byType(AuthRequiredNavScreen), findsOneWidget);
    expect(find.byType(CommonWebViewWidget), findsNothing);
  });

  group('add listing FAB', () {
    testWidgets('hidden when feature disabled', (t) async {
      stub([_tab('a')]);
      await pumpNav(t);
      expect(find.byType(FloatingActionButton), findsNothing);
    });

    testWidgets('guest tap shows sign-in dialog', (t) async {
      stub([_tab('a')]);
      await pumpNav(t, addListing: true);
      await t.tap(find.byType(FloatingActionButton));
      await t.pumpAndSettle();
      expect(find.text('please_login_to_continue'), findsWidgets);
      await t.tap(find.text('cancel'));
      await t.pumpAndSettle();
    });

    testWidgets('logged in tap pushes add-listing', (t) async {
      stub([_tab('a')]);
      final router = await pumpNav(t, addListing: true, loggedIn: true);
      await t.tap(find.byType(FloatingActionButton));
      await t.pumpAndSettle();
      expect(router.currentLocation, '/add-listing');
    });

    testWidgets('hidden while keyboard is open (also hides bar)', (t) async {
      stub([_tab('a')]);
      await pumpNav(t, addListing: true);
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(t.view.resetViewInsets);
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(DynamicBottomNavBar), findsNothing);
    });
  });

  testWidgets('system back from another tab returns to first tab', (t) async {
    stub([_tab('a'), _tab('b')]);
    await pumpNav(t);
    await t.tap(find.text('Tab b'));
    await t.pump();
    expect(selected(t), 1);
    await t.binding.handlePopRoute();
    await t.pump();
    expect(selected(t), 0);
  });

  testWidgets('lifecycle paused/resumed are handled', (t) async {
    stub([_tab('a')]);
    await pumpNav(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(find.byType(DynamicBottomNavBar), findsOneWidget);
  });

  testWidgets('logout, language change and locality toggle keep screens', (
    t,
  ) async {
    stub([_tab('a'), _tab('b')]);
    await pumpNav(t, loggedIn: true);
    auth.set(false); // true -> false
    await t.pump();
    final c = container(t);
    c.read(localizationControllerProvider.notifier).state = const Locale('de');
    await t.pump();
    home.bumpToggleVersion();
    await t.pump();
    expect(c.read(bottomNavigationProvider).screen, hasLength(2));
    expect(find.byType(DynamicBottomNavBar), findsOneWidget);
  });
}
