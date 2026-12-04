import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:onboarding/onboarding.dart' as onboarding_pkg;
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/auth/data/models/register_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/login_request_model.dart';
import 'package:template_b/feat/auth/domain/usecases/login_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/register_usecase.dart';
import 'package:template_b/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';

/// Bridges the `onboarding` package's in-carousel `registration` screen to
/// template_b's register use case. The package has no knowledge of this
/// app's auth layer, so without this callback every submit resolved to a
/// message-less failure ("something went wrong"). Calls the use case
/// directly rather than going through the (autoDispose) screen notifiers,
/// whose state would be gone across the awaits.
Future<onboarding_pkg.OnboardingSubmitResult>
handleOnboardingRegistrationSubmit(
  WidgetRef ref,
  Map<String, String> values,
) async {
  try {
    final result = await ref
        .read(registerUseCaseProvider)
        .call(
          RegisterRequestModel(
            email: (values['email'] ?? '').trim(),
            username: (values['username'] ?? '').trim().toLowerCase(),
            // Sent as typed: the registration rules already reject any
            // whitespace in the password.
            password: values['password'] ?? '',
            firstName: (values['firstName'] ?? '').trim(),
            lastName: (values['lastName'] ?? '').trim(),
          ),
        );
    final mapped = result.fold(
      (error) =>
          onboarding_pkg.OnboardingSubmitResult.failure(error.toString()),
      (response) =>
          onboarding_pkg.OnboardingSubmitResult.success(response.message),
    );
    return mapped;
  } catch (e) {
    return onboarding_pkg.OnboardingSubmitResult.failure(e.toString());
  }
}

/// Same as [handleOnboardingRegistrationSubmit] for the `login` screen.
/// Mirrors the side effects of `SignInNotifier.signIn` on success.
Future<onboarding_pkg.OnboardingSubmitResult> handleOnboardingLoginSubmit(
  WidgetRef ref,
  Map<String, String> values,
) async {
  try {
    final deviceId = ref
        .read(preferenceManagerProvider)
        .getStringOrEmpty(StorageKeys.deviceId);
    // A CMS login page can show email, username or both. The backend takes
    // one identifier: the email if filled, otherwise the username. An empty
    // email field is "" (not null), so `??` alone would send it.
    final email = (values['email'] ?? '').trim();
    final identifier = email.isNotEmpty
        ? email
        : (values['username'] ?? '').trim();
    final result = await ref
        .read(loginUseCaseProvider)
        .call(
          LoginRequestModel(
            username: identifier,
            password: (values['password'] ?? '').trim(),
            deviceId: deviceId,
          ),
        );
    final mapped = result.fold(
      (error) =>
          onboarding_pkg.OnboardingSubmitResult.failure(error.toString()),
      (response) {
        ref.read(authStateProvider.notifier).setLoggedIn();
        ref.read(bottomNavigationProvider.notifier).registerFcmTokenAfterAuth();
        ref.invalidate(profileControllerProvider);
        return onboarding_pkg.OnboardingSubmitResult.success(response.message);
      },
    );
    return mapped;
  } catch (e) {
    return onboarding_pkg.OnboardingSubmitResult.failure(e.toString());
  }
}
