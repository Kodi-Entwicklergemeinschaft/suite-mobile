import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';
import 'package:template_b/feat/sub_service/presentation/service_card.dart';
import 'package:template_b/feat/sub_service/presentation/sub_service_screen.dart';

import '../../helpers/small_features_fakes.dart';

class _MockHandler extends Mock implements TemplateBHandler {}

class _FakeContext extends Fake implements BuildContext {}

ServiceResponseModel svc(String id, String label) => ServiceResponseModel(
  id: id,
  slug: 'slug-$id',
  label: label,
  description: 'desc-$id',
  action: ActionResponseModel(type: 'feature', target: 't'),
);

void main() {
  late _MockHandler handler;

  setUpAll(() async {
    await initTestHyphenation();
    registerFallbackValue(ActionResponseModel());
    registerFallbackValue(_FakeContext());
  });

  setUp(() {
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
    templateBHandlerProvider.overrideWithValue(handler),
  ];

  group('pushed route (not a bottom tab)', () {
    testWidgets('renders cards and title', (tester) async {
      await tester.pumpL10n(
        SubServiceScreen(
          params: SubServiceScreenParams(
            title: 'Hub',
            services: [svc('1', 'One'), svc('2', 'Two')],
          ),
        ),
        overrides: overrides(),
      );
      await tester.pump();
      expect(find.text('Hub'), findsOneWidget);
      expect(find.byType(ServiceCard), findsNWidgets(2));
      expect(find.byType(SearchBarWidget), findsNothing);
    });

    testWidgets('null/empty services show no_data', (tester) async {
      await tester.pumpL10n(
        SubServiceScreen(params: SubServiceScreenParams(title: 'Hub')),
        overrides: overrides(),
      );
      await tester.pump();
      expect(find.text('no_data'), findsOneWidget);
      await tester.pumpL10n(
        SubServiceScreen(
          params: SubServiceScreenParams(title: 'Hub', services: []),
        ),
        overrides: overrides(),
      );
      await tester.pump();
      expect(find.text('no_data'), findsOneWidget);
    });

    testWidgets('tapping a card forwards enriched action to handler', (
      tester,
    ) async {
      await tester.pumpL10n(
        SubServiceScreen(
          params: SubServiceScreenParams(
            title: 'Hub',
            services: [svc('1', 'One')],
          ),
        ),
        overrides: overrides(),
      );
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
      expect(action.tenantServiceId, '1');
      expect(action.serviceSlug, 'slug-1');
      expect(action.serviceDescription, 'desc-1');
      expect(captured, contains('One'));
      expect(captured, contains(false));
    });

    testWidgets('screenName falls back when title empty', (tester) async {
      expect(
        SubServiceScreen(params: SubServiceScreenParams(title: 'X')).screenName,
        'X',
      );
      expect(
        SubServiceScreen(params: SubServiceScreenParams(title: '')).screenName,
        isNotEmpty,
      );
    });
  });

  group('bottom-bar tab', () {
    Future<void> pumpTab(WidgetTester tester, List<ServiceResponseModel> s) =>
        tester.pumpL10n(
          SubServiceScreen(
            params: SubServiceScreenParams(
              title: 'Tab',
              services: s,
              isBottomBarTab: true,
            ),
          ),
          overrides: overrides(),
        );

    testWidgets('shows search bar, title and seeded cards', (tester) async {
      await pumpTab(tester, [svc('1', 'Alpha'), svc('2', 'Beta')]);
      await tester.pump();
      await tester.pump();
      expect(find.byType(SearchBarWidget), findsOneWidget);
      expect(find.text('Tab'), findsOneWidget);
      expect(find.byType(ServiceCard), findsNWidgets(2));
    });

    testWidgets('typing filters cards and no match shows no_data', (
      tester,
    ) async {
      await pumpTab(tester, [svc('1', 'Alpha'), svc('2', 'Beta')]);
      await tester.pump();
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'alp');
      await tester.pump();
      expect(find.byType(ServiceCard), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump();
      expect(find.byType(ServiceCard), findsNothing);
      expect(find.text('no_data'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      expect(find.byType(ServiceCard), findsNWidgets(2));
    });

    testWidgets('empty services shows no_data', (tester) async {
      await pumpTab(tester, []);
      await tester.pump();
      await tester.pump();
      expect(find.text('no_data'), findsOneWidget);
    });
  });
}
