import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';
import 'package:template_b/feat/sub_service/presentation/service_card.dart';
import 'package:template_b/feat/sub_service/presentation/sub_service_screen.dart';

import '../../../helpers/profile_ui_harness.dart';
import '../../../helpers/screen_harness.dart';

ServiceResponseModel _svc(String id) => ServiceResponseModel(
  id: id,
  slug: 'slug-$id',
  label: 'Label $id',
  action: ActionResponseModel(type: 'feature', target: 't'),
);

const _light = 'https://example.com/light.png';
const _dark = 'https://example.com/dark.png';

Finder _bg(String url) =>
    find.byWidgetPredicate((w) => w is CommonImage && w.imagePath == url);

void main() {
  setUpAll(initScreenHarness);

  Future<void> pump(
    WidgetTester t, {
    List<ServiceResponseModel>? services,
    String? light,
    String? dark,
    bool showBg = true,
    Brightness brightness = Brightness.light,
  }) async {
    await t.pumpNamedScreen(
      SubServiceScreen(
        params: SubServiceScreenParams(
          title: 'Hub',
          services: services ?? [_svc('1'), _svc('2')],
          isBottomBarTab: true,
          showBgImage: showBg,
          lightBgImage: light,
          darkBgImage: dark,
        ),
      ),
      brightness: brightness,
      overrides: await profileUiOverrides(),
    );
    await t.pump();
  }

  testWidgets('tab with bg image shows cards plus the light image', (t) async {
    await pump(t, light: _light, dark: _dark);
    expect(find.byType(ServiceCard), findsNWidgets(2));
    expect(_bg(_light), findsOneWidget);
    expect(_bg(_dark), findsNothing);
    expect(find.text('Hub'), findsOneWidget);
  });

  testWidgets('dark theme uses the dark image', (t) async {
    await pump(t, light: _light, dark: _dark, brightness: Brightness.dark);
    expect(_bg(_dark), findsOneWidget);
    expect(_bg(_light), findsNothing);
  });

  testWidgets('missing url for the active theme draws no image', (t) async {
    await pump(t, light: null, dark: _dark);
    expect(_bg(_dark), findsNothing);
    expect(_bg(_light), findsNothing);
    expect(find.byType(ServiceCard), findsNWidgets(2));
  });

  testWidgets('empty url draws no image', (t) async {
    await pump(t, light: '');
    final inCards = find.descendant(
      of: find.byType(ServiceCard),
      matching: find.byType(CommonImage),
    );
    expect(
      find.byType(CommonImage).evaluate().length,
      inCards.evaluate().length,
    );
  });

  testWidgets('empty services with bg image shows no_data and the image', (
    t,
  ) async {
    await pump(t, services: [], light: _light);
    expect(find.text('no_data'), findsOneWidget);
    expect(_bg(_light), findsOneWidget);
  });

  testWidgets('search still filters inside the scrolling layout', (t) async {
    await pump(t, light: _light);
    await t.enterText(find.byType(TextField), 'Label 2');
    await t.pump();
    expect(find.byType(ServiceCard), findsOneWidget);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pump();
    expect(find.text('no_data'), findsOneWidget);
    expect(_bg(_light), findsOneWidget);
  });
}
