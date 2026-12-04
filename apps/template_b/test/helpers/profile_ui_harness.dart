import 'package:common_components/common_components.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/localizations.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart' show apiHelperProvider;
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';

import 'mocks.dart' show MockApiHelper;
import 'profile_prefs.dart';
import 'screen_harness.dart';
import 'small_features_fakes.dart' show FakeAuthNotifier;

class _KeyDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _KeyDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}

/// Records analytics events instead of sending them.
class RecordingAnalytics extends Mock implements AnalyticsService {
  final events = <AnalyticsEvent>[];

  RecordingAnalytics() {
    registerFallbackValue(
      AnalyticsEvent(category: 'c', action: 'a', name: 'n'),
    );
    when(() => logEvent(any())).thenAnswer((i) async {
      events.add(i.positionalArguments.first as AnalyticsEvent);
    });
    when(() => logScreenView(any())).thenAnswer((_) async {});
    when(() => logScreenEnd(any())).thenAnswer((_) async {});
  }

  bool sawAction(String action) => events.any((e) => e.action == action);
}

/// Base overrides every full-screen test needs: analytics, auth state and an
/// in-memory preference manager.
Future<List<Override>> profileUiOverrides({
  bool loggedIn = false,
  RecordingAnalytics? analytics,
  Map<String, Object> prefs = const {},
}) async {
  final p = await makeFakePrefs(prefs);
  return [
    analyticsServiceProvider.overrideWithValue(
      analytics ?? RecordingAnalytics(),
    ),
    preferenceManagerProvider.overrideWithValue(p),
    apiHelperProvider.overrideWithValue(MockApiHelper()),
    authStateProvider.overrideWith(() => FakeAuthNotifier(loggedIn)),
  ];
}

extension PumpNamedScreen on WidgetTester {
  /// Like `pumpScreen`, but stub routes are registered by *name* (and also
  /// by path `/<name>`), so `context.pushNamed/goNamed` work.
  Future<GoRouter> pumpNamedScreen(
    Widget screen, {
    List<Override> overrides = const [],
    List<String> stubNames = const [],
    Brightness brightness = Brightness.light,
    Size surfaceSize = const Size(375, 812),
    bool settle = false,
  }) async {
    view.physicalSize = surfaceSize;
    view.devicePixelRatio = 1.0;
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
    });
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => screen),
        for (final n in stubNames)
          GoRoute(path: '/$n', name: n, builder: (_, _) => RouteStub('/$n')),
      ],
      errorBuilder: (_, state) => RouteStub(state.uri.toString()),
    );
    await pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: ScreenUtilInit(
          designSize: const Size(375, 812),
          minTextAdapt: true,
          builder: (context, _) => MaterialApp.router(
            routerConfig: router,
            theme: screenTestTheme(brightness: brightness),
            locale: const Locale('en'),
            localizationsDelegates: const [
              _KeyDelegate(),
              DefaultWidgetsLocalizations.delegate,
              DefaultMaterialLocalizations.delegate,
            ],
            builder: (context, child) {
              initAppLocalizations(context);
              return child ?? const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    if (settle) {
      await pumpAndSettle();
    } else {
      await pump();
    }
    return router;
  }
}
