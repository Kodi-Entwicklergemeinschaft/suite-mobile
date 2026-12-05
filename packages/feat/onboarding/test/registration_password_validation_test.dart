import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locale/localizations.dart';
import 'package:locale/localizations_delegate.dart';
import 'package:onboarding/data/models/onboarding_form_field_model.dart';
import 'package:onboarding/data/models/onboarding_screen_model.dart';
import 'package:onboarding/data/models/onboarding_submit_result.dart';
import 'package:onboarding/localization/en.dart';
import 'package:onboarding/localization/onboarding_localizations.dart';
import 'package:onboarding/presentation/widgets/onboarding_dynamic_form_body.dart';

/// English text for [key], as the form renders it.
String _t(String key) => en[key]!;

Future<List<Map<String, String>>> _pumpForm(
  WidgetTester tester, {
  String screenType = OnboardingScreenType.registration,
}) async {
  final submitted = <Map<String, String>>[];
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
                    fields: [
                      OnboardingFormFieldModel(
                        key: 'password',
                        label: 'Password',
                        required: true,
                      ),
                      OnboardingFormFieldModel(
                        key: 'confirmPassword',
                        label: 'Confirm',
                        required: true,
                      ),
                    ],
                  ),
                  showLoginLink:
                      screenType == OnboardingScreenType.registration,
                  onSubmit: (values) async {
                    submitted.add(values);
                    return OnboardingSubmitResult.failure('stop');
                  },
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return submitted;
}

Finder get _password => find.byType(TextFormField).at(0);
Finder get _confirm => find.byType(TextFormField).at(1);

void main() {
  setUpAll(initializeOnboardingLocalizations);

  testWidgets('registration shows the rule list only while password is '
      'focused', (tester) async {
    await _pumpForm(tester);
    final hint = find.text(_t('onboarding_password_hint'));
    expect(hint, findsNothing);

    await tester.tap(_password);
    await tester.pump();
    expect(hint, findsOneWidget);

    await tester.tap(_confirm);
    await tester.pump();
    expect(hint, findsNothing);
  });

  testWidgets('login shows no rule list, even when focused', (tester) async {
    await _pumpForm(tester, screenType: OnboardingScreenType.login);
    await tester.tap(_password);
    await tester.pump();
    expect(find.text(_t('onboarding_password_hint')), findsNothing);
  });

  testWidgets('space inside the password errors while typing', (tester) async {
    await _pumpForm(tester);
    await tester.enterText(_password, 'Abc def1!');
    await tester.pump();
    // Still focused — no need to leave the field.
    expect(find.text(_t('onboarding_password_no_spaces')), findsOneWidget);

    await tester.enterText(_password, 'Abcdef1!');
    await tester.pump();
    expect(find.text(_t('onboarding_password_no_spaces')), findsNothing);
  });

  testWidgets('weak password errors while typing', (tester) async {
    await _pumpForm(tester);
    await tester.enterText(_password, 'abc');
    await tester.pump();
    expect(find.text(_t('onboarding_password_too_short')), findsOneWidget);
  });

  testWidgets('space at the start or end errors while typing', (tester) async {
    await _pumpForm(tester);
    await tester.enterText(_password, ' Abcdef1!');
    await tester.pump();
    expect(find.text(_t('onboarding_password_no_spaces')), findsOneWidget);

    await tester.enterText(_password, 'Abcdef1! ');
    await tester.pump();
    expect(find.text(_t('onboarding_password_no_spaces')), findsOneWidget);
  });

  testWidgets('password with outer spaces is not submitted', (tester) async {
    final submitted = await _pumpForm(tester);
    await tester.enterText(_password, '  Abcdef1!  ');
    await tester.enterText(_confirm, '  Abcdef1!  ');
    await tester.ensureVisible(find.text(_t('onboarding_registration_submit')));
    await tester.tap(find.text(_t('onboarding_registration_submit')));
    await tester.pumpAndSettle();
    expect(submitted, isEmpty);
  });

  testWidgets('valid password submits unchanged', (tester) async {
    final submitted = await _pumpForm(tester);
    await tester.enterText(_password, 'Abcdef1!');
    await tester.enterText(_confirm, 'Abcdef1!');
    await tester.ensureVisible(find.text(_t('onboarding_registration_submit')));
    await tester.tap(find.text(_t('onboarding_registration_submit')));
    await tester.pumpAndSettle();
    expect(submitted.single['password'], 'Abcdef1!');
  });

  testWidgets('confirm re-checks when the password changes', (tester) async {
    await _pumpForm(tester);
    await tester.enterText(_password, 'Abcdef1!');
    await tester.enterText(_confirm, 'Abcdef1!');
    await tester.pump();
    expect(find.text(_t('onboarding_passwords_do_not_match')), findsNothing);

    await tester.enterText(_password, 'Abcdef2!');
    await tester.pump();
    expect(find.text(_t('onboarding_passwords_do_not_match')), findsOneWidget);
  });

  testWidgets('password with inner space is not submitted', (tester) async {
    final submitted = await _pumpForm(tester);
    await tester.enterText(_password, 'Abc def1!');
    await tester.enterText(_confirm, 'Abc def1!');
    await tester.ensureVisible(find.text(_t('onboarding_registration_submit')));
    await tester.tap(find.text(_t('onboarding_registration_submit')));
    await tester.pumpAndSettle();
    expect(submitted, isEmpty);
  });

  testWidgets('umlauts count as lower / uppercase letters', (tester) async {
    await _pumpForm(tester);
    final weak = find.text(_t('onboarding_password_too_weak'));
    await tester.enterText(_password, 'äBCDEF1!');
    await tester.pump();
    expect(weak, findsNothing);
    await tester.enterText(_password, 'Äbcdef1!');
    await tester.pump();
    expect(weak, findsNothing);
    await tester.enterText(_password, 'äöüäöü1!');
    await tester.pump();
    expect(weak, findsOneWidget);
  });
}
