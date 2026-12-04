import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locale/translation_registry.dart';
import 'package:template_b/feat/settings/locale_selector.dart';

import '../../helpers/profile_ui_harness.dart';
import '../../helpers/screen_harness.dart';

void main() {
  setUpAll(initScreenHarness);

  setUp(() {
    TranslationRegistry.instance
      ..clear()
      ..registerTranslations('en', {
        'english': 'English',
        'spanish': 'Spanish',
        'german': 'German',
        'language': 'Language',
        'selectLanguage': 'Select language',
      })
      ..registerTranslations('de', {
        'english': 'Englisch',
        'german': 'Deutsch',
        'language': 'Sprache',
      })
      ..registerTranslations('es', {'spanish': 'Espanol'})
      ..registerTranslations('fr', {'x': 'y'});
    addTearDown(TranslationRegistry.instance.clear);
  });

  Future<void> pump(WidgetTester t, Widget w) async {
    await t.pumpNamedScreen(
      w,
      overrides: await profileUiOverrides(prefs: {'locale': 'en'}),
    );
  }

  testWidgets('lists every registered locale with mapped names', (t) async {
    await pump(t, const LocaleSelector());
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('German'), findsOneWidget);
    expect(find.text('Spanish'), findsOneWidget);
    expect(find.text('FR'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.byIcon(Icons.language), findsNWidgets(3));
  });

  testWidgets('dialog variant lists locales with the active one checked', (
    t,
  ) async {
    await pump(
      t,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => const LocaleSelectorDialog(),
          ),
          child: const Text('open'),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Select language'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(3));
    expect(find.text('Spanish'), findsOneWidget);
    expect(find.text('FR'), findsOneWidget);
  });
}
