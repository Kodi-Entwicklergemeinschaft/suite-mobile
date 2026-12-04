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

// The onboarding registration form must apply the same username, email and
// name rules as template_b's own sign-up screen (ValidationHelper).

String _t(String key) => en[key]!;

Future<List<Map<String, String>>> _pumpForm(
  WidgetTester tester, {
  String screenType = OnboardingScreenType.registration,
  bool required = true,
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
                      for (final key in ['username', 'email', 'password'])
                        OnboardingFormFieldModel(
                          key: key,
                          label: key,
                          required: required,
                        ),
                      for (final key in ['firstName', 'lastName'])
                        OnboardingFormFieldModel(
                          key: key,
                          label: key,
                          required: required,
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

// Render order: username, email, password, then firstName/lastName in one
// row.
Finder _field(int i) => find.byType(TextFormField).at(i);
Finder get _username => _field(0);
Finder get _email => _field(1);
Finder get _password => _field(2);
Finder get _firstName => _field(3);
Finder get _lastName => _field(4);

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.tap(field);
  await tester.enterText(field, text);
  // Leave the field: these fields check on unfocus, like template_b.
  await tester.tap(_password);
  await tester.pump();
}

Future<void> _submit(WidgetTester tester) async {
  final submit = find.text(_t('onboarding_registration_submit'));
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initializeOnboardingLocalizations);

  group('username', () {
    testWidgets('rule list shows only while username is focused', (
      tester,
    ) async {
      await _pumpForm(tester);
      final hint = find.text(_t('onboarding_username_hint'));
      expect(hint, findsNothing);

      await tester.tap(_username);
      await tester.pump();
      expect(hint, findsOneWidget);
      expect(find.text(_t('onboarding_password_hint')), findsNothing);

      await tester.tap(_password);
      await tester.pump();
      expect(hint, findsNothing);
      expect(find.text(_t('onboarding_password_hint')), findsOneWidget);
    });

    for (final (input, key) in [
      ('abc', 'onboarding_username_too_short'),
      ('abcdefghijklmnop', 'onboarding_username_too_long'),
      ('john doe', 'onboarding_username_no_spaces'),
      ('John123', 'onboarding_username_lowercase_only'),
      ('john-123', 'onboarding_username_lowercase_only'),
    ]) {
      testWidgets('"$input" shows $key', (tester) async {
        await _pumpForm(tester);
        await _type(tester, _username, input);
        expect(find.text(_t(key)), findsOneWidget);
      });
    }

    testWidgets('lowercase umlauts are accepted, uppercase is not', (
      tester,
    ) async {
      await _pumpForm(tester);
      final error = find.text(_t('onboarding_username_lowercase_only'));
      await _type(tester, _username, 'jürgen_92');
      expect(error, findsNothing);
      await _type(tester, _username, 'Jürgen_92');
      expect(error, findsOneWidget);
    });

    testWidgets('non-German letters are rejected, like the backend', (
      tester,
    ) async {
      await _pumpForm(tester);
      await _type(tester, _username, 'renée_01');
      expect(
        find.text(_t('onboarding_username_lowercase_only')),
        findsOneWidget,
      );
    });

    testWidgets('a valid username shows no error', (tester) async {
      await _pumpForm(tester);
      await _type(tester, _username, 'john_123');
      for (final key in [
        'onboarding_username_too_short',
        'onboarding_username_too_long',
        'onboarding_username_no_spaces',
        'onboarding_username_lowercase_only',
      ]) {
        expect(find.text(_t(key)), findsNothing);
      }
    });
  });

  group('email', () {
    testWidgets('an invalid email shows the error', (tester) async {
      await _pumpForm(tester);
      await _type(tester, _email, 'abc');
      expect(find.text(_t('onboarding_invalid_email')), findsOneWidget);
    });

    testWidgets('a valid email shows no error', (tester) async {
      await _pumpForm(tester);
      await _type(tester, _email, 'anna.mueller@example.de');
      expect(find.text(_t('onboarding_invalid_email')), findsNothing);
    });

    testWidgets('a + alias email shows no error', (tester) async {
      await _pumpForm(tester);
      await _type(tester, _email, 'name+tag@gmail.com');
      expect(find.text(_t('onboarding_invalid_email')), findsNothing);
    });
  });

  group('first / last name', () {
    testWidgets('names from any language are accepted', (tester) async {
      await _pumpForm(tester);
      await _type(tester, _firstName, 'Jürgen');
      await _type(tester, _lastName, 'Groß-Müller');
      expect(find.text(_t('onboarding_invalid_name')), findsNothing);
    });

    testWidgets('symbols are rejected', (tester) async {
      await _pumpForm(tester);
      await _type(tester, _firstName, 'Anna!');
      expect(find.text(_t('onboarding_invalid_name')), findsOneWidget);
    });
  });

  testWidgets('invalid fields block submit', (tester) async {
    final submitted = await _pumpForm(tester);
    await tester.enterText(_username, 'John Doe!');
    await tester.enterText(_email, 'abc');
    await tester.enterText(_password, 'Abcdef1!');
    await tester.enterText(_firstName, 'Anna');
    await tester.enterText(_lastName, 'Meier');
    await _submit(tester);
    expect(submitted, isEmpty);
  });

  testWidgets('valid fields submit', (tester) async {
    final submitted = await _pumpForm(tester);
    await tester.enterText(_username, 'john_123');
    await tester.enterText(_email, 'anna@example.de');
    await tester.enterText(_password, 'Abcdef1!');
    await tester.enterText(_firstName, 'Jürgen');
    await tester.enterText(_lastName, 'Müller');
    await _submit(tester);
    expect(submitted.single['username'], 'john_123');
  });

  testWidgets('optional fields left empty are not checked', (tester) async {
    final submitted = await _pumpForm(tester, required: false);
    await tester.enterText(_password, 'Abcdef1!');
    await _submit(tester);
    expect(submitted, hasLength(1));
  });

  testWidgets('login does not apply registration rules', (tester) async {
    final submitted = await _pumpForm(
      tester,
      screenType: OnboardingScreenType.login,
    );
    await tester.enterText(_username, 'John Doe!');
    await tester.enterText(_email, 'abc');
    await tester.enterText(_password, 'x');
    await tester.enterText(_firstName, 'Anna!');
    await tester.enterText(_lastName, 'x');
    await tester.tap(find.text(_t('onboarding_login_submit')));
    await tester.pumpAndSettle();
    expect(submitted, hasLength(1));
    expect(find.text(_t('onboarding_username_hint')), findsNothing);
  });

  group('login with optional identifiers', () {
    Future<List<Map<String, String>>> pumpLogin(WidgetTester tester) =>
        _pumpForm(
          tester,
          screenType: OnboardingScreenType.login,
          required: false,
        );

    Future<void> submitLogin(WidgetTester tester) async {
      await tester.tap(find.text(_t('onboarding_login_submit')));
      await tester.pumpAndSettle();
    }

    testWidgets('both identifiers empty blocks submit', (tester) async {
      final submitted = await pumpLogin(tester);
      await tester.enterText(_password, 'x');
      await submitLogin(tester);
      expect(submitted, isEmpty);
      expect(find.text(_t('onboarding_field_required')), findsNWidgets(2));
    });

    testWidgets('username alone is enough', (tester) async {
      final submitted = await pumpLogin(tester);
      await tester.enterText(_username, 'anna_92');
      await tester.enterText(_password, 'x');
      await submitLogin(tester);
      expect(submitted.single['username'], 'anna_92');
      expect(submitted.single['email'], '');
    });

    testWidgets('identifier error clears as soon as the other is typed', (
      tester,
    ) async {
      await pumpLogin(tester);
      final required = find.text(_t('onboarding_field_required'));
      // Touch email and leave it empty: neither identifier is filled yet.
      await tester.enterText(_email, 'a');
      await tester.enterText(_email, '');
      await tester.pump();
      expect(required, findsOneWidget);

      await tester.enterText(_username, 'anna_92');
      await tester.pump();
      expect(required, findsNothing);
    });

    testWidgets('email alone is enough', (tester) async {
      final submitted = await pumpLogin(tester);
      await tester.enterText(_email, 'anna@example.de');
      await tester.enterText(_password, 'x');
      await submitLogin(tester);
      expect(submitted, hasLength(1));
    });
  });

  testWidgets('login: optional username stays quiet when email is required', (
    tester,
  ) async {
    // The tenant setup from QA: email required, username optional.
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
                      screenType: OnboardingScreenType.login,
                      fields: [
                        OnboardingFormFieldModel(
                          key: 'email',
                          label: 'E-mail',
                          required: true,
                        ),
                        OnboardingFormFieldModel(
                          key: 'username',
                          label: 'Username',
                        ),
                        OnboardingFormFieldModel(
                          key: 'password',
                          label: 'Password',
                          required: true,
                        ),
                      ],
                    ),
                    showLoginLink: false,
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

    // Submit everything empty: only email and password say "required".
    await tester.tap(find.text(_t('onboarding_login_submit')));
    await tester.pumpAndSettle();
    expect(submitted, isEmpty);
    expect(find.text(_t('onboarding_field_required')), findsNWidgets(2));

    // Email + password filled, username empty: logs in.
    await tester.enterText(find.byType(TextFormField).at(0), 'a@b.de');
    await tester.enterText(find.byType(TextFormField).at(2), 'x');
    await tester.tap(find.text(_t('onboarding_login_submit')));
    await tester.pumpAndSettle();
    expect(submitted, hasLength(1));
  });
}
