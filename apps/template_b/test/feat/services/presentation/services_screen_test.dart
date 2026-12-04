import 'dart:async';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/home/state/home_state.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/services/domain/use_case/service_usecase.dart';
import 'package:template_b/feat/services/model/request/get_service_config_request_model.dart';
import 'package:template_b/feat/services/model/response/get_service_config_response_model.dart';
import 'package:template_b/feat/services/presentation/services_screen.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';
import 'package:template_b/feat/sub_service/presentation/service_card.dart';

import '../../../helpers/profile_ui_fakes.dart';
import '../../../helpers/profile_ui_harness.dart';
import '../../../helpers/screen_harness.dart';
import '../../../helpers/small_features_fakes.dart' show FakeHomeNotifier;

class _MockUc extends Mock implements ServiceUsecase {}

class _MockHandler extends Mock implements TemplateBHandler {}

class _FakeContext extends Fake implements BuildContext {}

GetServiceConfigResponseModel resp(
  List<String> labels, {
  bool hasNext = false,
}) => GetServiceConfigResponseModel(
  data: ServiceConfigDataModel(
    items: [
      for (final l in labels)
        ServiceResponseModel(
          id: 'id-$l',
          slug: 'slug-$l',
          label: l,
          description: 'desc-$l',
          action: ActionResponseModel(type: 'feature', target: 't'),
        ),
    ],
    meta: ServiceConfigMetaModel(hasNextPage: hasNext),
    config: ServiceConfigModel(
      filters: ServiceConfigFiltersModel(localityEnabled: false),
    ),
  ),
);

void main() {
  late _MockUc uc;
  late _MockHandler handler;
  late FakeHomeNotifier home;
  late RecordingAnalytics analytics;

  setUpAll(() async {
    await initScreenHarness();
    registerFallbackValue(GetServiceConfigRequestModel());
    registerFallbackValue(ActionResponseModel());
    registerFallbackValue(_FakeContext());
  });

  setUp(() {
    uc = _MockUc();
    handler = _MockHandler();
    analytics = RecordingAnalytics();
    when(
      () => handler.executeAction(
        any(),
        any(),
        title: any(named: 'title'),
        emitOpenEvent: any(named: 'emitOpenEvent'),
        navigationContext: any(named: 'navigationContext'),
      ),
    ).thenAnswer((_) async {});
  });

  Future<List<Override>> overrides() async => [
    ...await profileUiOverrides(loggedIn: true, analytics: analytics),
    serviceUsecaseProvider.overrideWithValue(uc),
    templateBHandlerProvider.overrideWithValue(handler),
    homeProvider.overrideWith(() => home),
    profileControllerProvider.overrideWith(() => UiProfileNotifier()),
  ];

  Future<void> pump(
    WidgetTester t,
    ServiceScreenParams params, {
    HomeState? homeState,
    Brightness brightness = Brightness.light,
  }) async {
    home = FakeHomeNotifier(homeState);
    await t.pumpNamedScreen(
      ServiceScreen(params: params),
      brightness: brightness,
      overrides: await overrides(),
      stubNames: ['edit_profile', 'help_support', 'sign_in'],
    );
    await t.pump();
    await t.pump();
  }

  Finder bgImage(String url) =>
      find.byWidgetPredicate((w) => w is CommonImage && w.imagePath == url);

  const lightUrl = 'https://example.com/light.png';
  const darkUrl = 'https://example.com/dark.png';

  testWidgets('tapping a card tracks the tap by slug', (t) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['Alpha'])));
    await pump(t, ServiceScreenParams(isBottomBarTab: true));
    await t.tap(find.byType(ServiceCard));
    await t.pump();
    final e = analytics.events.singleWhere((e) => e.action == 'click');
    expect(e.category, 'Service');
    expect(e.name, 'slug-Alpha');
  });

  testWidgets('themed background image shown below the grid (light)', (
    t,
  ) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['A'])));
    await pump(
      t,
      ServiceScreenParams(
        isBottomBarTab: true,
        showBgImage: true,
        lightBgImage: lightUrl,
        darkBgImage: darkUrl,
      ),
    );
    expect(bgImage(lightUrl), findsOneWidget);
    expect(find.byType(ServiceCard), findsOneWidget);
  });

  testWidgets('dark theme picks the dark background image', (t) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['A'])));
    await pump(
      t,
      ServiceScreenParams(
        isBottomBarTab: true,
        showBgImage: true,
        darkBgImage: darkUrl,
      ),
      brightness: Brightness.dark,
    );
    expect(bgImage(darkUrl), findsOneWidget);
    expect(bgImage(lightUrl), findsNothing);
  });

  testWidgets('missing background url renders nothing extra', (t) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['A'])));
    await pump(t, ServiceScreenParams(isBottomBarTab: true, showBgImage: true));
    final inCards = find.descendant(
      of: find.byType(ServiceCard),
      matching: find.byType(CommonImage),
    );
    expect(
      find.byType(CommonImage).evaluate().length,
      inCards.evaluate().length,
    );
  });

  testWidgets('empty list with background image keeps the image', (t) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp([])));
    await pump(
      t,
      ServiceScreenParams(
        isBottomBarTab: true,
        showBgImage: true,
        lightBgImage: lightUrl,
      ),
    );
    expect(find.text('no_data'), findsOneWidget);
    expect(bgImage(lightUrl), findsOneWidget);
  });

  testWidgets('paginating overlays a spinner on the background image', (
    t,
  ) async {
    final second =
        Completer<Either<Exception, GetServiceConfigResponseModel>>();
    var calls = 0;
    when(() => uc.call(any())).thenAnswer((_) {
      calls++;
      return calls == 1
          ? Future.value(
              Right(resp([for (var i = 0; i < 12; i++) 'S$i'], hasNext: true)),
            )
          : second.future;
    });
    await pump(
      t,
      ServiceScreenParams(
        isBottomBarTab: true,
        showBgImage: true,
        lightBgImage: lightUrl,
      ),
    );
    await t.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -3000),
    );
    await t.pump();
    await t.pump();
    expect(calls, 2);
    expect(find.byType(CommonCircularProgessIndicator), findsOneWidget);
    second.complete(Right(resp(['more'])));
    await t.pump();
    await t.pump();
  });

  testWidgets('scrolling to the end loads the next page with the search', (
    t,
  ) async {
    when(() => uc.call(any())).thenAnswer(
      (_) async =>
          Right(resp([for (var i = 0; i < 12; i++) 'S$i'], hasNext: true)),
    );
    await pump(t, ServiceScreenParams(isBottomBarTab: true));
    await t.enterText(find.byType(TextField), 'abc');
    await t.pump();
    await t.pump();
    clearInteractions(uc);
    await t.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -3000),
    );
    await t.pump();
    await t.pump();
    final req =
        verify(() => uc.call(captureAny())).captured.last
            as GetServiceConfigRequestModel;
    expect(req.page, 2);
    expect(req.search, 'abc');
  });

  testWidgets('no next page means no further fetch', (t) async {
    when(() => uc.call(any())).thenAnswer(
      (_) async => Right(resp([for (var i = 0; i < 12; i++) 'S$i'])),
    );
    await pump(t, ServiceScreenParams(isBottomBarTab: true));
    await t.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -3000),
    );
    await t.pump();
    verify(() => uc.call(any())).called(1);
  });

  testWidgets('pull to refresh refetches page 1', (t) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['A'])));
    await pump(t, ServiceScreenParams(isBottomBarTab: true));
    await t.fling(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 400),
      1000,
    );
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    verify(() => uc.call(any())).called(greaterThanOrEqualTo(2));
  });

  testWidgets('hamburger menu opens the drawer when enabled', (t) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['A'])));
    await pump(
      t,
      ServiceScreenParams(),
      homeState: HomeState(
        config: HomeConfigModel(
          order: const [],
          hamburgerMenu: HamburgerMenuConfig(visible: true),
        ),
      ),
    );
    await t.tap(find.byIcon(Icons.menu));
    await t.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);
    expect(find.text('help_support'), findsOneWidget);
  });

  testWidgets('a locality toggle reloads page 1 behind a loader', (t) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['A'])));
    await pump(t, ServiceScreenParams(isBottomBarTab: true));
    clearInteractions(uc);
    home.bumpToggleVersion();
    await t.pump();
    await t.pump();
    await t.pump();
    final req =
        verify(() => uc.call(captureAny())).captured.last
            as GetServiceConfigRequestModel;
    expect(req.page, 1);
  });
}
