import 'package:network/network.dart';

import '../../presentation/utils/onboarding_dark_assets.dart';

/// A single selectable card on an `accountChoice` screen (e.g. "Create an
/// account" / "Continue without an account").
class OnboardingChoiceOptionModel
    implements BaseModel<OnboardingChoiceOptionModel> {
  final String key;
  final String label;
  final String? description;
  final String? icon;

  /// Dark-mode variant of [icon]; absent from the payload when not uploaded.
  final String? iconDark;

  OnboardingChoiceOptionModel({
    this.key = '',
    this.label = '',
    this.description,
    this.icon,
    this.iconDark,
  });

  String? iconFor({required bool? dark}) =>
      pickOnboardingAsset(light: icon, darkValue: iconDark, dark: dark);

  @override
  OnboardingChoiceOptionModel fromJson(Map<String, dynamic> json) {
    return OnboardingChoiceOptionModel(
      key: json['key'] as String? ?? '',
      label: json['label'] as String? ?? '',
      description: json['description'] as String?,
      icon: json['icon'] as String?,
      iconDark: json['iconDark'] as String?,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'label': label,
      'description': description,
      'icon': icon,
      'iconDark': iconDark,
    };
  }
}
