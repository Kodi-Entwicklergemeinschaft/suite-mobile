import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:onboarding/onboarding.dart' as onboarding_pkg;
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/controller/signin_controller.dart';
import 'package:template_b/feat/auth/controller/signup_controller.dart';
import 'package:template_b/feat/auth/state/signin_state.dart';
import 'package:template_b/feat/auth/state/signup_state.dart';
import 'package:template_b/feat/auth/ui/signin_screen.dart';
import 'package:template_b/feat/auth/ui/signup_screen.dart';
import 'package:template_b/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_b/feat/bottom_navigation/state/bottom_navigation_state.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:theme/theme.dart';

import '../../../helpers/auth_flow_harness.dart';
import '../../../helpers/profile_ui_harness.dart';
import '../../../helpers/small_features_fakes.dart' show FakeProfileNotifier;

class _FakeSignIn extends SignInNotifier {
  SignInState next = const SignInState();
  String? username;
  String? password;
  int calls = 0;

  @override
  SignInState build() => const SignInState();

  @override
  Future<void> signIn({
    required String usernameOrEmail,
    required String password,
  }) async {
    calls++;
    username = usernameOrEmail;
    this.password = password;
    state = next;
  }

  @override
  void toggleShowPassword() {
    state = state.copyWith(showPassword: !state.showPassword);
  }
}

class _FakeSignUp extends SignUpNotifier {
  SignUpState next = const SignUpState();
  String? username;
  String? email;
  int calls = 0;

  @override
  SignUpState build() => const SignUpState();

  @override
  Future<void> signUp({
    required String username,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    calls++;
    this.username = username;
    this.email = email;
    state = next;
  }

  @override
  void toggleShowPassword() {
    state = state.copyWith(showPassword: !state.showPassword);
  }

  @override
  void toggleShowConfirmPassword() {
    state = state.copyWith(showConfirmPassword: !state.showConfirmPassword);
  }

  @override
  void setUsernameFocused(bool focused) {
    state = state.copyWith(isUsernameFocused: focused);
  }

  @override
  void setPasswordFocused(bool focused) {
    state = state.copyWith(isPasswordFocused: focused);
  }
}

class _FakeOnboarding extends onboarding_pkg.OnboardingController {
  _FakeOnboarding(this.initial);

  final onboarding_pkg.OnboardingState initial;

  @override
  onboarding_pkg.OnboardingState build() => initial;

  @override
  Future<void> loadScreens() async {}

  @override
  void setCurrentIndex(int index) {
    state = state.copyWith(currentIndex: index);
  }
}

class _FakeBottomNav extends BottomNavigationController {
  @override
  BottomNavigationState build() =>
      BottomNavigationState(true, 0, null, [], null);

  @override
  Future<void> loadConfig() async {}

  @override
  void setSelectedIndexBySlug(String slug) {}

  @override
  void refreshIndexedStack() {}

  @override
  void registerFcmTokenAfterAuth() {}
}

void main() {
  late _FakeSignIn signIn;
  late _FakeSignUp signUp;
  late _FakeOnboarding onboarding;

  setUp(() {
    signIn = _FakeSignIn();
    signUp = _FakeSignUp();
    onboarding = _FakeOnboarding(
      const onboarding_pkg.OnboardingState(isLoading: false),
    );
  });

  Future<List<Override>> overrides({
    Map<String, Object> prefs = const {},
    bool onboardingEnabled = false,
  }) async {
    return [
      ...(await profileUiOverrides(prefs: prefs)),
      // The CMS login page is only used when the tenant has onboarding on.
      if (onboardingEnabled)
        appThemeProvider.overrideWithValue(
          const AppTheme(
            colors: AppColors.defaultColors,
            font: AppFont.defaultFont,
            onboardingEnabled: true,
          ),
        ),
      signInControllerProvider.overrideWith(() => signIn),
      signUpControllerProvider.overrideWith(() => signUp),
      onboarding_pkg.onboardingControllerProvider.overrideWith(
        () => onboarding,
      ),
      bottomNavigationProvider.overrideWith(() => _FakeBottomNav()),
      profileControllerProvider.overrideWith(() => FakeProfileNotifier()),
    ];
  }

  group('SignInScreen', () {
    testWidgets('renders the default login form', (tester) async {
      await pumpAuthFlow(
        tester,
        const SignInScreen(),
        path: '/sign_in',
        name: 'sign_in',
        stubNames: const [
          'bottom_navigation',
          'forgot_password',
          'sign_up',
          'onboarding',
        ],
        overrides: await overrides(),
      );

      expect(find.text('sign_in'), findsWidgets);
      expect(find.byType(CommonTextField), findsNWidgets(2));
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      expect(find.text('forgot_password'), findsOneWidget);
      expect(find.text('sign_up'), findsOneWidget);
    });

    testWidgets('blocks submit until both fields are filled', (tester) async {
      await pumpAuthFlow(
        tester,
        const SignInScreen(),
        path: '/sign_in',
        name: 'sign_in',
        overrides: await overrides(),
      );
      await tester.tap(find.widgetWithText(AppButton, 'sign_in').last);
      await tester.pump();

      expect(find.text('error_field_required'), findsNWidgets(2));
      expect(signIn.calls, 0);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('toggles password visibility', (tester) async {
      await pumpAuthFlow(
        tester,
        const SignInScreen(),
        path: '/sign_in',
        name: 'sign_in',
        overrides: await overrides(),
      );
      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();
      expect(find.byIcon(Icons.visibility), findsOneWidget);
    });

    testWidgets('signs in with trimmed credentials and navigates on success', (
      tester,
    ) async {
      signIn.next = const SignInState(
        state: StateEnum.success,
        message: 'welcome',
      );
      await pumpAuthFlow(
        tester,
        const SignInScreen(),
        path: '/sign_in',
        name: 'sign_in',
        stubNames: const ['bottom_navigation'],
        overrides: await overrides(prefs: {'auth_role': 'citizen'}),
      );

      await tester.enterText(
        find.byType(TextFormField).first,
        '  jane@example.com  ',
      );
      await tester.enterText(find.byType(TextFormField).last, ' secret ');
      await tester.tap(find.widgetWithText(AppButton, 'sign_in').last);
      await tester.pumpAndSettle();

      expect(signIn.username, 'jane@example.com');
      expect(signIn.password, 'secret');
      expect(find.text('stub:bottom_navigation'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('shows the error message on failure', (tester) async {
      signIn.next = const SignInState(
        state: StateEnum.errorSnackBar,
        message: 'bad credentials',
      );
      await pumpAuthFlow(
        tester,
        const SignInScreen(),
        path: '/sign_in',
        name: 'sign_in',
        overrides: await overrides(),
      );
      await tester.enterText(find.byType(TextFormField).first, 'jane');
      await tester.enterText(find.byType(TextFormField).last, 'secret');
      await tester.tap(find.widgetWithText(AppButton, 'sign_in').last);
      await tester.pumpAndSettle();
      expect(find.text('bad credentials'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('opens the registration info sheet', (tester) async {
      await pumpAuthFlow(
        tester,
        const SignInScreen(),
        path: '/sign_in',
        name: 'sign_in',
        overrides: await overrides(),
      );
      await tester.tap(find.text('info'));
      await tester.pumpAndSettle();
      expect(find.text('info_title'), findsOneWidget);
      expect(
        find.textContaining('registration_step1_label', findRichText: true),
        findsOneWidget,
      );
      await tester.tap(find.text('cancel'));
      await tester.pumpAndSettle();
      expect(find.text('info_title'), findsNothing);
    });

    testWidgets('navigates to forgot password and sign up', (tester) async {
      final router = await pumpAuthFlow(
        tester,
        const SignInScreen(),
        path: '/sign_in',
        name: 'sign_in',
        stubNames: const ['forgot_password', 'sign_up'],
        overrides: await overrides(),
      );
      await tester.tap(find.text('forgot_password'));
      await tester.pumpAndSettle();
      expect(find.text('stub:forgot_password'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('sign_up'));
      await tester.pumpAndSettle();
      expect(find.text('stub:sign_up'), findsOneWidget);
    });

    testWidgets('honours CMS login field order and labels', (tester) async {
      onboarding = _FakeOnboarding(
        onboarding_pkg.OnboardingState(
          isLoading: false,
          screens: [
            onboarding_pkg.OnboardingScreenModel(
              screenType: 'login',
              fields: [
                onboarding_pkg.OnboardingFormFieldModel(
                  key: 'password',
                  label: 'PWD',
                ),
                onboarding_pkg.OnboardingFormFieldModel(
                  key: 'email',
                  label: 'MAIL',
                ),
                onboarding_pkg.OnboardingFormFieldModel(
                  key: 'unknown',
                  label: 'NOPE',
                ),
              ],
            ),
          ],
        ),
      );
      await pumpAuthFlow(
        tester,
        const SignInScreen(),
        path: '/sign_in',
        name: 'sign_in',
        overrides: await overrides(onboardingEnabled: true),
      );
      expect(find.text('PWD'), findsOneWidget);
      expect(find.text('MAIL'), findsOneWidget);
      expect(find.text('NOPE'), findsNothing);
    });
  });

  group('SignUpScreen', () {
    testWidgets('renders all default fields and hints', (tester) async {
      await pumpAuthFlow(
        tester,
        const SignUpScreen(),
        path: '/sign_up',
        name: 'sign_up',
        overrides: await overrides(),
      );
      expect(find.byType(CommonTextField), findsNWidgets(6));
      expect(find.byIcon(Icons.visibility_off), findsNWidgets(2));

      await tester.tap(find.byType(TextFormField).first);
      await tester.pump();
      expect(find.text('username_hint'), findsOneWidget);
    });

    testWidgets('validates the form before submitting', (tester) async {
      await pumpAuthFlow(
        tester,
        const SignUpScreen(),
        path: '/sign_up',
        name: 'sign_up',
        overrides: await overrides(),
      );
      await tester.tap(find.widgetWithText(AppButton, 'sign_up').last);
      await tester.pump();
      expect(signUp.calls, 0);
      expect(find.text('error_field_required'), findsWidgets);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('rejects a weak password and mismatched confirmation', (
      tester,
    ) async {
      await pumpAuthFlow(
        tester,
        const SignUpScreen(),
        path: '/sign_up',
        name: 'sign_up',
        overrides: await overrides(),
      );
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'jane_doe');
      await tester.enterText(fields.at(1), 'Jane');
      await tester.enterText(fields.at(2), 'Doe');
      await tester.enterText(fields.at(3), 'weakpass');
      await tester.enterText(fields.at(4), 'different');
      await tester.enterText(fields.at(5), 'jane@example.com');
      await tester.tap(find.widgetWithText(AppButton, 'sign_up').last);
      await tester.pump();

      expect(signUp.calls, 0);
      expect(find.text('error_password_too_weak'), findsOneWidget);
      expect(find.text('error_passwords_dont_match'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('submits valid data and pops on success', (tester) async {
      signUp.next = const SignUpState(
        state: StateEnum.success,
        message: 'registered',
      );
      await pumpAuthFlow(
        tester,
        const SignUpScreen(),
        path: '/sign_up',
        name: 'sign_up',
        overrides: await overrides(),
      );
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'jane_doe');
      await tester.enterText(fields.at(1), 'Jane');
      await tester.enterText(fields.at(2), 'Doe');
      await tester.enterText(fields.at(3), 'Str0ng!pass');
      await tester.enterText(fields.at(4), 'Str0ng!pass');
      await tester.enterText(fields.at(5), ' jane@example.com ');
      await tester.tap(find.widgetWithText(AppButton, 'sign_up').last);
      await tester.pumpAndSettle();

      expect(signUp.calls, 1);
      expect(signUp.username, 'jane_doe');
      expect(signUp.email, 'jane@example.com');
      expect(find.text('home-stub'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('shows the server error', (tester) async {
      signUp.next = const SignUpState(
        state: StateEnum.errorSnackBar,
        message: 'taken',
      );
      await pumpAuthFlow(
        tester,
        const SignUpScreen(),
        path: '/sign_up',
        name: 'sign_up',
        overrides: await overrides(),
      );
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'jane_doe');
      await tester.enterText(fields.at(1), 'Jane');
      await tester.enterText(fields.at(2), 'Doe');
      await tester.enterText(fields.at(3), 'Str0ng!pass');
      await tester.enterText(fields.at(4), 'Str0ng!pass');
      await tester.enterText(fields.at(5), 'jane@example.com');
      await tester.tap(find.widgetWithText(AppButton, 'sign_up').last);
      await tester.pumpAndSettle();
      expect(find.text('taken'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
    });
  });
}
