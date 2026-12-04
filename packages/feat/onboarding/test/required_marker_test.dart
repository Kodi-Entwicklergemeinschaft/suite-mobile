import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locale/localizations.dart';
import 'package:locale/localizations_delegate.dart';
import 'package:onboarding/data/models/onboarding_form_field_model.dart';
import 'package:onboarding/data/models/onboarding_screen_model.dart';
import 'package:onboarding/data/models/onboarding_submit_result.dart';
import 'package:onboarding/localization/onboarding_localizations.dart';
import 'package:onboarding/presentation/widgets/onboarding_dynamic_form_body.dart';

// " *" after a field's label marks it as required. Driven by the CMS
// `required` flag; on login the password and a lone identifier are marked
// too, since login can't work without them.

Future<void> _pump(
  WidgetTester tester,
  String screenType,
  List<OnboardingFormFieldModel> fields,
) async {
  await tester.pumpWidget(
    ProviderScope(
      child: ScreenUtilInit(
        designSize: const Size(400, 900),
        builder: (_, _) => MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizationsDelegate.delegate,
          supportedLocales: const [Locale('en')],
          home: Builder(
            builder: (context) {
              initAppLocalizations(context);
              return Scaffold(
                body: OnboardingDynamicFormBody(
                  screen: OnboardingScreenModel(
                    screenType: screenType,
                    fields: fields,
                  ),
                  showLoginLink:
                      screenType == OnboardingScreenType.registration,
                  onSubmit: (_) async => OnboardingSubmitResult.failure('x'),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

OnboardingFormFieldModel _f(String key, {bool required = false}) =>
    OnboardingFormFieldModel(key: key, label: key, required: required);

void main() {
  setUpAll(initializeOnboardingLocalizations);

  testWidgets('registration follows the CMS flag', (tester) async {
    await _pump(tester, OnboardingScreenType.registration, [
      _f('username'),
      _f('email', required: true),
      _f('password', required: true),
    ]);
    expect(find.text('username'), findsOneWidget);
    expect(find.text('email *'), findsOneWidget);
    expect(find.text('password *'), findsOneWidget);
  });

  testWidgets('login marks the password and a lone identifier', (tester) async {
    await _pump(tester, OnboardingScreenType.login, [
      _f('username'),
      _f('password'),
    ]);
    expect(find.text('username *'), findsOneWidget);
    expect(find.text('password *'), findsOneWidget);
  });

  testWidgets('login with both identifiers follows the CMS flag', (
    tester,
  ) async {
    await _pump(tester, OnboardingScreenType.login, [
      _f('email', required: true),
      _f('username'),
      _f('password', required: true),
    ]);
    expect(find.text('email *'), findsOneWidget);
    expect(find.text('username'), findsOneWidget);
    expect(find.text('password *'), findsOneWidget);
  });
}
