import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';
import 'package:template_b/feat/settings/presentation/select_language_screen.dart';

import '../../../helpers/profile_ui_fakes.dart';
import '../../../helpers/profile_ui_harness.dart';
import '../../../helpers/screen_harness.dart';

void main() {
  setUpAll(initScreenHarness);

  Future<UiProfileNotifier> pump(
    WidgetTester t, {
    ProfileState? state,
    bool loggedIn = false,
    Map<String, Object> prefs = const {},
  }) async {
    final fake = UiProfileNotifier(state);
    await t.pumpNamedScreen(
      const SelectLanguageScreen(),
      overrides: [
        ...await profileUiOverrides(loggedIn: loggedIn, prefs: prefs),
        profileControllerProvider.overrideWith(() => fake),
      ],
    );
    await t.pump();
    return fake;
  }

  testWidgets('falls back to the shipped languages and loads from backend', (
    t,
  ) async {
    final fake = await pump(t);
    // This build ships English and German only.
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Deutsch'), findsOneWidget);
    final list = t.widget<ListView>(find.byType(ListView));
    final delegate = list.childrenDelegate as SliverChildBuilderDelegate;
    expect(delegate.estimatedChildCount, 2);
    expect(fake.cityLanguageCalls, 1);
    expect(fake.languagePreferenceCalls, 0);
  });

  testWidgets('logged in users also load their language preference', (t) async {
    final fake = await pump(t, loggedIn: true);
    expect(fake.cityLanguageCalls, 1);
    expect(fake.languagePreferenceCalls, 1);
  });

  testWidgets('backend list restricts rows to the shipped languages', (
    t,
  ) async {
    final fake = await pump(
      t,
      state: ProfileState(
        enabledLanguages: ['de', 'xx'],
        preferredLanguage: 'xx',
      ),
    );
    // 'xx' has no translations in this build, so only German is listed.
    expect(find.byType(Radio<String>), findsNWidgets(1));
    expect(find.text('Deutsch'), findsOneWidget);
    expect(find.text('XX'), findsNothing);
    expect(find.text('English'), findsNothing);
    // already loaded -> no reload
    expect(fake.cityLanguageCalls, 0);
    final radios = t.widgetList<Radio<String>>(find.byType(Radio<String>));
    expect(radios.every((r) => r.groupValue == 'xx'), isTrue);
  });

  testWidgets('selection defaults to the saved device locale', (t) async {
    await pump(t, prefs: {'locale': 'de'});
    final radios = t.widgetList<Radio<String>>(find.byType(Radio<String>));
    expect(radios.first.groupValue, 'de');
  });

  testWidgets('tapping the language that is already selected is a no-op', (
    t,
  ) async {
    final fake = await pump(
      t,
      state: ProfileState(
        enabledLanguages: ['en', 'de'],
        preferredLanguage: 'en',
      ),
    );
    await t.tap(find.text('English'));
    await t.pump();
    final radios = t.widgetList<Radio<String>>(find.byType(Radio<String>));
    expect(radios.first.groupValue, 'en');
    expect(fake.state.isChangingLanguage, isFalse);
  });

  testWidgets('tapping while a change is in progress is ignored', (t) async {
    await pump(
      t,
      state: ProfileState(
        enabledLanguages: ['en', 'de'],
        preferredLanguage: 'en',
        isChangingLanguage: true,
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await t.tap(find.text('Deutsch'), warnIfMissed: false);
    await t.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows spinner instead of list while languages load', (t) async {
    await pump(t, state: ProfileState(isLoadingLanguages: true));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(Radio<String>), findsNothing);
  });

  testWidgets('error state surfaces a snackbar once', (t) async {
    final fake = await pump(t, state: ProfileState(enabledLanguages: ['en']));
    fake.emit(
      ProfileState(
        enabledLanguages: ['en'],
        state: StateEnum.errorSnackBar,
        message: 'lang failed',
      ),
    );
    await t.pump();
    await t.pump();
    expect(find.text('lang failed'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
  });
}
