import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/home/state/home_state.dart';
import 'package:template_b/feat/profile/presentation/screens/help_support_screen.dart';

import '../../../../helpers/profile_ui_fakes.dart';
import '../../../../helpers/profile_ui_harness.dart';
import '../../../../helpers/screen_harness.dart';
import '../../../../helpers/small_features_fakes.dart' show FakeHomeNotifier;

void main() {
  setUpAll(initScreenHarness);

  Future<RecordingAnalytics> pump(WidgetTester t, {HomeState? home}) async {
    final analytics = RecordingAnalytics();
    await t.pumpNamedScreen(
      HelpSupportScreen(params: HelpSupportScreenParams(title: 'Help')),
      overrides: [
        ...await profileUiOverrides(analytics: analytics),
        homeProvider.overrideWith(() => FakeHomeNotifier(home)),
      ],
      stubNames: ['feedback', 'common_web_view'],
    );
    return analytics;
  }

  testWidgets('shows title and feedback only without faq', (t) async {
    await pump(t);
    expect(find.text('Help'), findsOneWidget);
    expect(find.text('feedback'), findsOneWidget);
    expect(find.byIcon(Icons.help_center_outlined), findsNothing);
  });

  testWidgets('feedback navigates to the feedback route', (t) async {
    await pump(t);
    await t.tap(find.text('feedback'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('route:/feedback')), findsOneWidget);
  });

  testWidgets('faq entry logs event and opens web view', (t) async {
    final analytics = await pump(
      t,
      home: HomeState(faqData: faqWithUrl('https://faq.de')),
    );
    await t.tap(find.text('FAQ title'));
    await t.pumpAndSettle();
    expect(analytics.sawAction('faq_open_click'), isTrue);
    expect(
      find.byKey(const ValueKey('route:/common_web_view')),
      findsOneWidget,
    );
  });

  testWidgets('faq hidden for empty url', (t) async {
    await pump(t, home: HomeState(faqData: faqWithUrl('')));
    expect(find.text('FAQ title'), findsNothing);
  });
}
