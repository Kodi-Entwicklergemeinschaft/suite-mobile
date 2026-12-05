import 'package:flutter/material.dart';

/// Whether onboarding images should follow the theme's light/dark mode.
///
/// Only template_b opts in (via `OnboardingScreen.useDarkAssetVariants`).
/// Template_a onboarding is always dark and must keep using the light keys
/// only, so by default this scope is absent/disabled and `…Dark` keys are
/// ignored.
class OnboardingDarkAssetsScope extends InheritedWidget {
  final bool enabled;

  const OnboardingDarkAssetsScope({
    super.key,
    required this.enabled,
    required super.child,
  });

  /// `null` = dark variants disabled (use light keys only); otherwise whether
  /// the current theme is dark.
  static bool? isDarkOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<OnboardingDarkAssetsScope>();
    if (scope == null || !scope.enabled) return null;
    return Theme.of(context).brightness == Brightness.dark;
  }

  @override
  bool updateShouldNotify(OnboardingDarkAssetsScope old) =>
      enabled != old.enabled;
}

bool _has(String? v) => v != null && v.isNotEmpty;

/// [dark] == null → variants disabled, light only (existing behaviour).
/// Dark mode: dark → light. Light mode: light → dark.
String? pickOnboardingAsset({
  required String? light,
  required String? darkValue,
  required bool? dark,
}) {
  if (dark == null) return light;
  final order = dark ? [darkValue, light] : [light, darkValue];
  for (final v in order) {
    if (_has(v)) return v;
  }
  return light;
}

List<String> pickOnboardingAssetList({
  required List<String> light,
  required List<String> darkValue,
  required bool? dark,
}) {
  if (dark == null) return light;
  final order = dark ? [darkValue, light] : [light, darkValue];
  for (final v in order) {
    if (v.isNotEmpty) return v;
  }
  return light;
}
