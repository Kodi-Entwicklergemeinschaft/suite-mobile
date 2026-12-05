import 'package:locale/locale_initializer.dart';
import 'package:onboarding/localization/de.dart';
import 'package:onboarding/localization/en.dart';

/// Initialize onboarding feature translations.
/// Call this in your app's main.dart after initializing the locale package.
void initializeOnboardingLocalizations() {
  LocaleInitializer.registerFeatureTranslations('en', en);
  LocaleInitializer.registerFeatureTranslations('de', de);
}
