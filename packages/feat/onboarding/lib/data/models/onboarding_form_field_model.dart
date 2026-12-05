import 'package:network/network.dart';

/// A single backend-configured input field on a `registration`/`login`
/// screen (e.g. `{key: "email", label: "E-mail", required: true}`).
class OnboardingFormFieldModel implements BaseModel<OnboardingFormFieldModel> {
  final String key;
  final String label;
  final bool required;

  OnboardingFormFieldModel({
    this.key = '',
    this.label = '',
    this.required = false,
  });

  @override
  OnboardingFormFieldModel fromJson(Map<String, dynamic> json) {
    return OnboardingFormFieldModel(
      key: json['key'] as String? ?? '',
      label: json['label'] as String? ?? '',
      required: json['required'] as bool? ?? false,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {'key': key, 'label': label, 'required': required};
  }
}
