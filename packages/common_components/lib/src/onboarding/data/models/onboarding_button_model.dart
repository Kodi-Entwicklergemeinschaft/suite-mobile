import 'package:network/network.dart';

class CommonOnboardingButtonBehavior {
  CommonOnboardingButtonBehavior._();

  static const String next = 'next';
  static const String previous = 'previous';
  static const String skip = 'skip';
  static const String proceed = 'proceed';
  static const String signin = 'signin';
  static const String signup = 'signup';

  static const String viewTermsOfUse = 'view_terms_of_use';

  static const String viewPrivacyPolicy = 'view_privacy_policy';
}

class CommonOnboardingButtonModel
    implements BaseModel<CommonOnboardingButtonModel> {
  final String label;
  final String behavior;
  final Map<String, dynamic>? actionConfig;

  CommonOnboardingButtonModel({
    this.label = '',
    this.behavior = '',
    this.actionConfig,
  });

  @override
  CommonOnboardingButtonModel fromJson(Map<String, dynamic> json) {
    return CommonOnboardingButtonModel(
      label: json['label'] as String? ?? '',
      behavior: _normalizeBehavior(json['behavior']),
      actionConfig: json['actionConfig'] as Map<String, dynamic>?,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {'label': label, 'behavior': behavior, 'actionConfig': actionConfig};
  }

  /// `behavior` is CMS-authored free text but every consumer dispatches on it
  /// with `switch`/`==` against the lowercase constants in
  /// [CommonOnboardingButtonBehavior] — an exact-match test. A button saved as
  /// "Skip" or " skip " would therefore miss its case and fall through to the
  /// default "advance one page" path, which from a registration screen lands
  /// on the adjacent login screen. Normalising once here keeps content entry
  /// from changing navigation behaviour.
  static String _normalizeBehavior(dynamic value) =>
      value is String ? value.trim().toLowerCase() : '';

  static CommonOnboardingButtonModel? fromJsonOrNull(dynamic json) {
    if (json == null) return null;
    return CommonOnboardingButtonModel().fromJson(json as Map<String, dynamic>);
  }
}
