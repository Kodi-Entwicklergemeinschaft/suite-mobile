import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locale/localizations.dart';
import 'package:locale/localizations_delegate.dart';
import 'package:locale/translation_registry.dart';

void main() {
  final registry = TranslationRegistry.instance;

  setUp(() {
    registry.clear();
    registry.registerTranslations('en', {'greeting': 'Hello'});
    registry.registerTranslations('it', {'greeting': 'Ciao'});
    registry.registerTranslations('kmr', {'greeting': 'Silav'});
  });

  tearDown(registry.clear);

  Future<void> pumpApp(WidgetTester tester, Locale locale) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizationsDelegate.delegate,
        supportedLocales: AppLocalizationsDelegate.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('t')),
            body: Text(
              AppLocalizations.of(context).getTranslatedString('greeting'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('kmr builds with English framework strings', (tester) async {
    await pumpApp(tester, const Locale('kmr'));

    expect(tester.takeException(), isNull);
    expect(find.text('Silav'), findsOneWidget);
    final context = tester.element(find.byType(Scaffold));
    expect(MaterialLocalizations.of(context).okButtonLabel, 'OK');
  });

  testWidgets('supported locale keeps native framework strings',
      (tester) async {
    await pumpApp(tester, const Locale('it'));

    expect(find.text('Ciao'), findsOneWidget);
    final context = tester.element(find.byType(Scaffold));
    expect(
      MaterialLocalizations.of(context).cancelButtonLabel,
      'Annulla',
    );
  });
}
