import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/legal/constant/legal_type.dart';
import 'package:template_b/feat/legal/controller/legal_controller.dart';
import 'package:template_b/feat/legal/model/response/legal_response_model.dart';
import 'package:template_b/feat/profile/presentation/screens/legal_screen.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

import '../../../../helpers/profile_ui_fakes.dart';
import '../../../../helpers/profile_ui_harness.dart';
import '../../../../helpers/screen_harness.dart';

LegalData _item(LegalType type, {String? url}) => LegalData(
  key: type.name,
  action: url == null
      ? null
      : ActionResponseModel(
          type: 'url_webview',
          config: ConfigResponseModel(url: url),
        ),
);

void main() {
  setUpAll(initScreenHarness);

  Future<UiLegalNotifier> pump(
    WidgetTester t, {
    LegalResponseModel? response,
    String? error,
    bool loading = false,
  }) async {
    final fake = UiLegalNotifier(
      response: response,
      error: error,
      loading: loading,
    );
    await t.pumpNamedScreen(
      const LegalScreen(),
      overrides: [
        ...await profileUiOverrides(),
        legalControllerProvider.overrideWith(() => fake),
      ],
      stubNames: ['common_web_view'],
    );
    await t.pump();
    return fake;
  }

  testWidgets('requests imprint on open and lists base entries', (t) async {
    final fake = await pump(t);
    expect(fake.requested, [LegalType.imprint]);
    expect(find.text('imprint'), findsOneWidget);
    expect(find.text('privacy_policy'), findsOneWidget);
    expect(find.text('terms_of_use'), findsOneWidget);
    expect(find.text('accessibility'), findsNothing);
  });

  testWidgets('accessibility entry appears when backend provides it', (
    t,
  ) async {
    await pump(
      t,
      response: LegalResponseModel(
        data: [_item(LegalType.accessibility, url: 'https://a.de')],
      ),
    );
    expect(find.text('accessibility'), findsOneWidget);
  });

  testWidgets('accessibility hidden when it has no action', (t) async {
    await pump(
      t,
      response: LegalResponseModel(data: [_item(LegalType.accessibility)]),
    );
    expect(find.text('accessibility'), findsNothing);
  });

  testWidgets('tapping an entry with an action opens the web view', (t) async {
    await pump(
      t,
      response: LegalResponseModel(
        data: [
          _item(LegalType.imprint, url: 'https://imprint.de'),
          _item(LegalType.privacyPolicy, url: 'https://p.de'),
          _item(LegalType.termsOfUse, url: 'https://t.de'),
          _item(LegalType.accessibility, url: 'https://a.de'),
        ],
      ),
    );
    for (final label in [
      'imprint',
      'privacy_policy',
      'terms_of_use',
      'accessibility',
    ]) {
      await t.tap(find.text(label));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('route:/common_web_view')),
        findsOneWidget,
        reason: label,
      );
      final nav = Navigator.of(t.element(find.byType(Scaffold).last));
      nav.pop();
      await t.pumpAndSettle();
    }
  });

  testWidgets('tapping an entry without data does nothing', (t) async {
    await pump(t);
    await t.tap(find.text('terms_of_use'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('route:/common_web_view')), findsNothing);
  });

  testWidgets('load error surfaces a snackbar', (t) async {
    await pump(t, error: 'boom');
    await t.pump();
    expect(find.text('boom'), findsOneWidget);
  });

  testWidgets('shows a blocking progress overlay while loading', (t) async {
    await pump(t, loading: true);
    expect(find.byType(CommonCircularProgessIndicator), findsOneWidget);
  });

  testWidgets('tapping an entry missing from the response does nothing', (
    t,
  ) async {
    await pump(
      t,
      response: LegalResponseModel(
        data: [_item(LegalType.accessibility, url: 'https://a.de')],
      ),
    );
    await t.tap(find.text('imprint'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('route:/common_web_view')), findsNothing);
  });
}
