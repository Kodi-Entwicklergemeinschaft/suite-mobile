import 'dart:async';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/dashbboard/domain/usecase/dashboard_usecase.dart';
import 'package:template_b/feat/dashbboard/model/response/dashboard_config_response_model.dart';
import 'package:template_b/feat/dashbboard/presentation/dashboard_card.dart';
import 'package:template_b/feat/dashbboard/presentation/dashboard_screen.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

import '../../helpers/small_features_fakes.dart';

class _MockUsecase extends Mock implements DashboardUsecase {}

class _MockHandler extends Mock implements TemplateBHandler {}

void main() {
  late _MockUsecase usecase;
  late _MockHandler handler;

  setUpAll(() {
    registerFallbackValue(ActionResponseModel());
    registerFallbackValue(_FakeContext());
  });

  setUp(() {
    usecase = _MockUsecase();
    handler = _MockHandler();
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
    dashboardUseCaseProvider.overrideWithValue(usecase),
    templateBHandlerProvider.overrideWithValue(handler),
  ];

  ServiceResponseModel service(String id, String label) => ServiceResponseModel(
    id: id,
    slug: 'slug-$id',
    label: label,
    description: 'desc-$id',
    serviceImage: null,
    action: ActionResponseModel(type: 'feature', target: 'x'),
  );

  testWidgets('shows progress indicator until loaded', (tester) async {
    final completer = Completer<Either<Exception, BaseModel>>();
    when(() => usecase.call(any())).thenAnswer((_) => completer.future);
    await tester.pumpL10n(const DashboardScreen(), overrides: overrides());
    await tester.pump();
    expect(find.byType(CommonCircularProgessIndicator), findsOneWidget);
    completer.complete(Right(DashboardConfigResponseModel()));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CommonCircularProgessIndicator), findsNothing);
  });

  testWidgets('shows no_data when list empty', (tester) async {
    when(
      () => usecase.call(any()),
    ).thenAnswer((_) async => Right(DashboardConfigResponseModel()));
    await tester.pumpL10n(const DashboardScreen(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.text('no_data'), findsOneWidget);
    expect(find.text('dashboard'), findsOneWidget);
  });

  testWidgets('shows no_data after fetch error', (tester) async {
    when(
      () => usecase.call(any()),
    ).thenAnswer((_) async => Left(Exception('x')));
    await tester.pumpL10n(const DashboardScreen(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.text('no_data'), findsOneWidget);
  });

  testWidgets('renders a card per service and uses custom title', (
    tester,
  ) async {
    when(() => usecase.call(any())).thenAnswer(
      (_) async => Right(
        DashboardConfigResponseModel(
          serviceResponseModelList: [
            service('1', 'Alpha'),
            service('2', 'Beta'),
          ],
        ),
      ),
    );
    await tester.pumpL10n(
      const DashboardScreen(title: 'Custom'),
      overrides: overrides(),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(DashboardCard), findsNWidgets(2));
    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
    expect(find.text('Custom'), findsOneWidget);
  });

  testWidgets('tapping a card forwards enriched action to the handler', (
    tester,
  ) async {
    when(() => usecase.call(any())).thenAnswer(
      (_) async => Right(
        DashboardConfigResponseModel(
          serviceResponseModelList: [service('1', 'Alpha')],
        ),
      ),
    );
    await tester.pumpL10n(const DashboardScreen(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Alpha'));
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
    final action = captured[0] as ActionResponseModel;
    expect(action.tenantServiceId, '1');
    expect(action.serviceSlug, 'slug-1');
    expect(action.serviceDescription, 'desc-1');
    expect(captured, contains('Alpha'));
    expect(captured, contains(false));
  });

  testWidgets('card exposes a button semantics label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpL10n(
      DashboardCard(serviceResponseModel: service('1', 'Alpha')),
      overrides: overrides(),
    );
    expect(
      tester.getSemantics(find.byType(DashboardCard)),
      matchesSemantics(label: 'Alpha', isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });
}

class _FakeContext extends Fake implements BuildContext {}
