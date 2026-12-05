import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:template_b/analytics_config/data/models/analytics_config.dart';
import 'package:template_b/analytics_config/presentation/analytics_config_provider.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/feat/splash/controllers/splash_controller.dart';
import 'package:template_b/feat/splash/presentation/splash_screen.dart';
import 'package:template_b/feat/splash/state/splash_state.dart';
import 'package:theme/theme.dart';

import '../../../helpers/profile_ui_harness.dart';
import '../../../helpers/screen_harness.dart';

class _Splash extends SplashNotifier {
  _Splash([this.initial = const SplashState()]);
  final SplashState initial;
  int initCalls = 0;

  @override
  SplashState build() => initial;

  @override
  Future<void> initializeApp() async => initCalls++;

  void emit(SplashState s) => state = s;
}

const _decided = {
  StorageKeys.analyticsConsentDecided: true,
  StorageKeys.analyticsConsentGranted: true,
};

const _enabledAnalytics = AnalyticsConfig(
  isEnabled: true,
  matomoUrl: 'http://m',
  siteId: '1',
);

void main() {
  setUpAll(initScreenHarness);

  late _Splash splash;

  Future<GoRouter> pump(
    WidgetTester t, {
    SplashState initial = const SplashState(),
    Map<String, Object> prefs = _decided,
    AnalyticsConfig config = const AnalyticsConfig.disabled(),
    AppTheme? theme,
    Brightness brightness = Brightness.light,
  }) async {
    splash = _Splash(initial);
    return t.pumpNamedScreen(
      const SplashScreen(),
      brightness: brightness,
      overrides: [
        ...await profileUiOverrides(prefs: prefs),
        splashControllerProvider.overrideWith(() => splash),
        analyticsConfigProvider.overrideWith((ref) async => config),
        if (theme != null) appThemeProvider.overrideWithValue(theme),
      ],
      stubNames: ['bottom_navigation', 'onboarding'],
    );
  }

  AppTheme themeWithSplash(String url) => AppTheme(
    colors: AppColors.defaultColors,
    font: const AppFont(fontFamily: 'Roboto'),
    assets: AppAssets(logoUrl: '', splashUrl: url),
  );

  testWidgets('starts bootstrap and shows a spinner while loading', (t) async {
    await pump(t);
    await t.pump();
    expect(splash.initCalls, 1);
    expect(find.byType(CommonCircularProgessIndicator), findsOneWidget);
  });

  testWidgets('shows the splash image once loaded', (t) async {
    await pump(
      t,
      initial: const SplashState(isLoading: false),
      theme: themeWithSplash('https://example.com/splash.png'),
    );
    expect(find.byType(CommonCircularProgessIndicator), findsNothing);
    expect(find.byType(CommonImage), findsOneWidget);
  });

  testWidgets('empty splash url renders a placeholder box', (t) async {
    await pump(
      t,
      initial: const SplashState(isLoading: false),
      theme: themeWithSplash(''),
      brightness: Brightness.dark,
    );
    expect(find.byType(CommonImage), findsNothing);
    expect(find.byType(CommonCircularProgessIndicator), findsNothing);
  });

  testWidgets('success navigates to the bottom navigation after 2s', (t) async {
    final router = await pump(t);
    splash.emit(const SplashState(isLoading: false, isSuccess: true));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(router.currentLocation, '/');
    await t.pump(const Duration(seconds: 2));
    await t.pumpAndSettle();
    expect(router.currentLocation, '/bottom_navigation');
  });

  testWidgets('success can route to onboarding', (t) async {
    final router = await pump(t);
    splash.emit(
      const SplashState(
        isLoading: false,
        isSuccess: true,
        destination: SplashDestination.onboarding,
      ),
    );
    await t.pump();
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(router.currentLocation, '/onboarding');
  });

  testWidgets('does not navigate while still loading', (t) async {
    final router = await pump(t);
    splash.emit(const SplashState(isLoading: true, isSuccess: true));
    await t.pump();
    await t.pump(const Duration(seconds: 3));
    expect(router.currentLocation, '/');
  });

  testWidgets('first launch shows consent dialog; allow continues', (t) async {
    final router = await pump(t, prefs: {}, config: _enabledAnalytics);
    splash.emit(const SplashState(isLoading: false, isSuccess: true));
    await t.pump();
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.text('analytics_consent_title'), findsOneWidget);
    expect(router.currentLocation, '/');
    await t.tap(find.text('analytics_consent_allow'));
    await t.pumpAndSettle();
    expect(router.currentLocation, '/bottom_navigation');
  });

  testWidgets('deny in the consent dialog also continues', (t) async {
    final router = await pump(t, prefs: {}, config: _enabledAnalytics);
    splash.emit(const SplashState(isLoading: false, isSuccess: true));
    await t.pump();
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    await t.tap(find.text('analytics_consent_deny'));
    await t.pumpAndSettle();
    expect(router.currentLocation, '/bottom_navigation');
  });

  testWidgets('no consent dialog when analytics is disabled for tenant', (
    t,
  ) async {
    final router = await pump(t, prefs: {});
    splash.emit(const SplashState(isLoading: false, isSuccess: true));
    await t.pump();
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(find.text('analytics_consent_title'), findsNothing);
    expect(router.currentLocation, '/bottom_navigation');
  });
}
