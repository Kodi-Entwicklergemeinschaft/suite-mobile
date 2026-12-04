import 'dart:async';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/services/domain/use_case/service_usecase.dart';
import 'package:template_b/feat/services/model/request/get_service_config_request_model.dart';
import 'package:template_b/feat/services/model/response/get_service_config_response_model.dart';
import 'package:template_b/feat/services/presentation/services_screen.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';
import 'package:template_b/feat/sub_service/presentation/service_card.dart';
import 'package:template_b/routes/app_routes.dart';

import '../../helpers/small_features_fakes.dart';

class _MockUc extends Mock implements ServiceUsecase {}

class _MockHandler extends Mock implements TemplateBHandler {}

class _FakeContext extends Fake implements BuildContext {}

GetServiceConfigResponseModel resp(
  List<String> labels, {
  bool locality = false,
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
      filters: ServiceConfigFiltersModel(localityEnabled: locality),
    ),
  ),
);

void main() {
  late _MockUc uc;
  late _MockHandler handler;
  late FakeHomeNotifier home;

  setUpAll(() async {
    await initTestHyphenation();
    registerFallbackValue(GetServiceConfigRequestModel());
    registerFallbackValue(ActionResponseModel());
    registerFallbackValue(_FakeContext());
  });

  setUp(() {
    uc = _MockUc();
    handler = _MockHandler();
    home = FakeHomeNotifier();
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

  List<Override> overrides() => [
    serviceUsecaseProvider.overrideWithValue(uc),
    templateBHandlerProvider.overrideWithValue(handler),
    homeProvider.overrideWith(() => home),
    profileControllerProvider.overrideWith(() => FakeProfileNotifier()),
  ];

  Widget tab({String? title}) => ServiceScreen(
    params: ServiceScreenParams(title: title, isBottomBarTab: true),
  );

  testWidgets('shows loader then cards from usecase', (tester) async {
    final completer =
        Completer<Either<Exception, GetServiceConfigResponseModel>>();
    when(() => uc.call(any())).thenAnswer((_) => completer.future);
    await tester.pumpL10n(tab(), overrides: overrides());
    await tester.pump();
    expect(find.byType(CommonCircularProgessIndicator), findsOneWidget);
    completer.complete(Right(resp(['Alpha', 'Beta'])));
    await tester.pump();
    await tester.pump();
    expect(find.byType(ServiceCard), findsNWidgets(2));
  });

  testWidgets('initial fetch requests page 1', (tester) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp([])));
    await tester.pumpL10n(tab(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    final req =
        verify(() => uc.call(captureAny())).captured.first
            as GetServiceConfigRequestModel;
    expect(req.page, 1);
    expect(req.search, isNull);
  });

  testWidgets('header uses translation key by default', (tester) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['A'])));
    await tester.pumpL10n(tab(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.text('services'), findsOneWidget);
  });

  testWidgets('custom title wins', (tester) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['A'])));
    await tester.pumpL10n(tab(title: 'Angebote'), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.text('Angebote'), findsOneWidget);
    expect(find.text('services'), findsNothing);
  });

  testWidgets('empty result shows no_data', (tester) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp([])));
    await tester.pumpL10n(tab(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.text('no_data'), findsOneWidget);
    expect(find.byType(ServiceCard), findsNothing);
  });

  testWidgets('typing in search refetches page 1 with the term', (
    tester,
  ) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['A'])));
    await tester.pumpL10n(tab(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    clearInteractions(uc);
    await tester.enterText(find.byType(TextField), 'bus');
    await tester.pump();
    await tester.pump();
    final req =
        verify(() => uc.call(captureAny())).captured.last
            as GetServiceConfigRequestModel;
    expect(req.page, 1);
    expect(req.search, 'bus');
  });

  testWidgets('tapping a card forwards enriched action to the handler', (
    tester,
  ) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['Alpha'])));
    await tester.pumpL10n(tab(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byType(ServiceCard));
    await tester.pump();
    final captured = verify(
      () => handler.executeAction(
        any(),
        captureAny(),
        title: captureAny(named: 'title'),
        emitOpenEvent: captureAny(named: 'emitOpenEvent'),
        navigationContext: any(named: 'navigationContext'),
      ),
    ).captured;
    final action = captured.whereType<ActionResponseModel>().single;
    expect(action.tenantServiceId, 'id-Alpha');
    expect(action.serviceSlug, 'slug-Alpha');
    expect(action.serviceDescription, 'desc-Alpha');
    expect(captured, contains('Alpha'));
    expect(captured, contains(false));
  });

  testWidgets('no filter icon when backend disables locality filter', (
    tester,
  ) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['A'])));
    await tester.pumpL10n(tab(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.filter_list), findsNothing);
  });

  testWidgets('filter icon shown when backend enables locality filter', (
    tester,
  ) async {
    when(
      () => uc.call(any()),
    ).thenAnswer((_) async => Right(resp(['A'], locality: true)));
    await tester.pumpL10n(tab(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.filter_list), findsOneWidget);
  });

  testWidgets('filter icon navigates to the locality filter route', (
    tester,
  ) async {
    when(
      () => uc.call(any()),
    ).thenAnswer((_) async => Right(resp(['A'], locality: true)));
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(body: tab()),
        ),
        GoRoute(
          name: AppRouteConstants.localityFilter.name,
          path: AppRouteConstants.localityFilter.path,
          builder: (_, _) => const Scaffold(body: Text('FILTER PAGE')),
        ),
      ],
    );
    await tester.pumpL10nRouter(router, overrides: overrides());
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byIcon(Icons.filter_list));
    await tester.pumpAndSettle();
    expect(find.text('FILTER PAGE'), findsOneWidget);
  });

  testWidgets('non-tab variant shows a back button that pops', (tester) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['A'])));
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => context.push('/services'),
                child: const Text('go'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/services',
          builder: (_, _) => ServiceScreen(params: ServiceScreenParams()),
        ),
      ],
    );
    await tester.pumpL10nRouter(router, overrides: overrides());
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.byType(ServiceScreen), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.byType(ServiceScreen), findsNothing);
    expect(find.text('go'), findsOneWidget);
  });

  testWidgets('tab variant has no back button', (tester) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right(resp(['A'])));
    await tester.pumpL10n(tab(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    expect(find.byIcon(Icons.menu), findsNothing);
  });
}
