import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/feat/template_app_bar_builder/template_app_bar_builder.dart';

import '../../helpers/profile_l10n.dart';
import '../../helpers/profile_prefs.dart';

Widget _host() => Builder(
  builder: (context) => Scaffold(appBar: templateAppBarBuilder(context)),
);

void main() {
  late MockAnalyticsService analytics;
  setUp(() {
    analytics = MockAnalyticsService();
  });

  group('NavTabTitleScope', () {
    testWidgets('maybeOf returns title or null', (tester) async {
      String? inside;
      String? outside;
      await tester.pumpAppL10n(
        Column(
          children: [
            Builder(
              builder: (c) {
                outside = NavTabTitleScope.maybeOf(c);
                return const SizedBox();
              },
            ),
            NavTabTitleScope(
              title: 'Tab',
              child: Builder(
                builder: (c) {
                  inside = NavTabTitleScope.maybeOf(c);
                  return const SizedBox();
                },
              ),
            ),
          ],
        ),
      );
      expect(inside, 'Tab');
      expect(outside, isNull);
    });

    test('updateShouldNotify only when title changes', () {
      const a = NavTabTitleScope(title: 'a', child: SizedBox());
      const same = NavTabTitleScope(title: 'a', child: SizedBox());
      const other = NavTabTitleScope(title: 'b', child: SizedBox());
      expect(a.updateShouldNotify(same), false);
      expect(other.updateShouldNotify(a), true);
    });
  });

  group('templateAppBarBuilder', () {
    testWidgets('uses tab title when in a NavTabTitleScope', (tester) async {
      await tester.pumpAppL10n(
        NavTabTitleScope(title: '  Waste  ', child: _host()),
        overrides: [analyticsServiceProvider.overrideWithValue(analytics)],
      );
      expect(find.text('Waste'), findsOneWidget);
    });

    testWidgets('falls back to translation key without router/title', (
      tester,
    ) async {
      await tester.pumpAppL10n(
        _host(),
        overrides: [analyticsServiceProvider.overrideWithValue(analytics)],
      );
      expect(find.text('waste_calendar_title'), findsOneWidget);
    });

    testWidgets('blank tab title falls back', (tester) async {
      await tester.pumpAppL10n(
        NavTabTitleScope(title: '   ', child: _host()),
        overrides: [analyticsServiceProvider.overrideWithValue(analytics)],
      );
      expect(find.text('waste_calendar_title'), findsOneWidget);
    });

    testWidgets('uses route extra title when present', (tester) async {
      final router = GoRouter(
        routes: [GoRoute(path: '/', builder: (_, _) => _host())],
        initialLocation: '/',
        initialExtra: {'title': 'From Route'},
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [analyticsServiceProvider.overrideWithValue(analytics)],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();
      expect(find.text('From Route'), findsOneWidget);
    });
  });
}
