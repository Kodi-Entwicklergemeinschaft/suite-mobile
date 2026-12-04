import 'package:common_components/common_components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:template_b/feat/showcase_service/data/model/showcase_service_model.dart';
import 'package:template_b/feat/showcase_service/presentation/showcase_screen.dart';
import 'package:template_b/feat/showcase_service/routes/showcase_service_routes.dart';

import '../../helpers/small_features_fakes.dart';

const model = ShowcaseServiceModel(
  id: '1',
  title: 'Our app',
  description: 'Get it',
  mode: ShowcaseMode.appLinks,
  accordions: [],
  appStore: ShowcaseAppLinkModel(url: 'https://a', label: 'App Store'),
  playStore: ShowcaseAppLinkModel(url: 'https://p', label: 'Google Play'),
);

void main() {
  testWidgets('forwards model fields to CommonShowcaseScreen', (tester) async {
    await tester.pumpL10n(const ShowcaseScreen(service: model));
    await tester.pump();
    final screen = tester.widget<CommonShowcaseScreen>(
      find.byType(CommonShowcaseScreen),
    );
    expect(screen.title, 'Our app');
    expect(screen.description, 'Get it');
    expect(screen.mode, ShowcaseMode.appLinks);
    expect(screen.appStore?.label, 'App Store');
    expect(screen.playStore?.label, 'Google Play');
    expect(screen.accordions, isEmpty);
  });

  testWidgets('route builds ShowcaseScreen from extra', (tester) async {
    final router = GoRouter(
      initialLocation: ShowcaseServiceRoutes.screen.path,
      initialExtra: model,
      routes: showcaseServiceRoutes,
    );
    await tester.pumpL10nRouter(router);
    await tester.pump();
    expect(find.byType(ShowcaseScreen), findsOneWidget);
    expect(
      tester.widget<ShowcaseScreen>(find.byType(ShowcaseScreen)).service,
      same(model),
    );
  });
}
