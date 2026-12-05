/// Centralized constants for the onboarding package.
class OnboardingConstants {
  OnboardingConstants._();

  static const String onboardingScreensConfig =
      '/api/app-config/onboarding/screens';

  static String onboardingScreenFields(String screenType) =>
      '/api/app-config/onboarding/screens/$screenType/fields';

  static const String onboardingCompleted = 'onboarding_completed';
}
