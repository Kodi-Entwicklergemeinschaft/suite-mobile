import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:template_b/routes/router_provider.dart';

import '../helpers/provider_container.dart';

void main() {
  group('AppRouteConstants', () {
    test('names are unique', () {
      final names = AppRouteConstants.values.map((e) => e.name).toList();
      expect(names.toSet().length, names.length);
    });

    test('paths are unique and absolute', () {
      final paths = AppRouteConstants.values.map((e) => e.path).toList();
      expect(paths.toSet().length, paths.length);
      for (final p in paths) {
        expect(p, startsWith('/'));
      }
    });

    test('key auth routes keep their paths', () {
      expect(AppRouteConstants.splash.path, '/splash');
      expect(AppRouteConstants.signIn.path, '/sign_in');
      expect(AppRouteConstants.bottomNavigation.path, '/bottom_navigation');
    });
  });

  group('appRoute table', () {
    test('GoRoute names and paths are unique', () {
      final names = appRoute.map((r) => r.name).toList();
      final paths = appRoute.map((r) => r.path).toList();
      expect(names.toSet().length, names.length);
      expect(paths.toSet().length, paths.length);
    });

    test('GoRoutes named after an AppRouteConstants entry use its path', () {
      final known = {for (final c in AppRouteConstants.values) c.name: c.path};
      for (final r in appRoute) {
        // Some routes (e.g. showcase) are declared outside the enum.
        if (!known.containsKey(r.name)) continue;
        expect(r.path, known[r.name], reason: 'path of ${r.name}');
      }
    });

    test('auth and splash routes are registered', () {
      final names = appRoute.map((r) => r.name).toSet();
      expect(
        names,
        containsAll([
          AppRouteConstants.splash.name,
          AppRouteConstants.signIn.name,
          AppRouteConstants.signUp.name,
          AppRouteConstants.forgotPassword.name,
          AppRouteConstants.bottomNavigation.name,
        ]),
      );
    });
  });

  group('goRouterProvider', () {
    test('starts at splash and has no redirect (no auth gating in router)', () {
      final c = makeContainer();
      final router = c.read(goRouterProvider);
      expect(router, isA<GoRouter>());
      expect(
        router.routeInformationProvider.value.uri.path,
        AppRouteConstants.splash.path,
      );
      expect(
        router.configuration.routes.length,
        greaterThanOrEqualTo(appRoute.length),
      );
    });

    test('invalidate creates a fresh router and navigator key', () {
      final c = makeContainer();
      final first = c.read(goRouterProvider);
      final firstKey = navigatorKey;
      c.invalidate(goRouterProvider);
      final second = c.read(goRouterProvider);
      expect(identical(first, second), isFalse);
      expect(identical(firstKey, navigatorKey), isFalse);
    });
  });
}
