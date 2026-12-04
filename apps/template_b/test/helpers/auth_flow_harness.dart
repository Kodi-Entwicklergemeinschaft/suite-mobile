import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/localizations.dart';

import 'screen_harness.dart';

class _KeyDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _KeyDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}

/// Pushes [screen] at [path] on top of a router whose named stub routes make
/// `goNamed`/`pushNamed` work, so the auth screens can be exercised end to end
/// (including `context.pop()` on success).
Future<GoRouter> pumpAuthFlow(
  WidgetTester tester,
  Widget screen, {
  required String path,
  String? name,
  List<String> stubNames = const [],
  List<Override> overrides = const [],
  Size surfaceSize = const Size(375, 812),
}) async {
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('home-stub')),
      ),
      GoRoute(path: path, name: name, builder: (_, _) => screen),
      for (final n in stubNames)
        GoRoute(
          path: '/$n',
          name: n,
          builder: (_, state) => Scaffold(body: Text('stub:${state.name}')),
        ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        minTextAdapt: true,
        builder: (context, _) => MaterialApp.router(
          routerConfig: router,
          theme: screenTestTheme(),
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
  await tester.pump();

  router.push(path);
  await tester.pumpAndSettle();
  return router;
}
