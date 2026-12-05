import 'package:network/network.dart';

import 'onboarding_form_field_model.dart';

class OnboardingScreenFieldsResponseModel
    implements BaseModel<OnboardingScreenFieldsResponseModel> {
  final List<OnboardingFormFieldModel> fields;
  final String? heading;
  final String? logoImage;
  final String? logoImageDark;
  final String? description;

  OnboardingScreenFieldsResponseModel({
    this.fields = const [],
    this.heading,
    this.logoImage,
    this.logoImageDark,
    this.description,
  });

  @override
  OnboardingScreenFieldsResponseModel fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    return OnboardingScreenFieldsResponseModel(
      fields:
          (data['fields'] as List?)
              ?.map(
                (e) => OnboardingFormFieldModel().fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const [],
      heading: data['heading'] as String?,
      logoImage: data['logoImage'] as String?,
      logoImageDark: data['logoImageDark'] as String?,
      description: data['description'] as String?,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'fields': fields.map((e) => e.toJson()).toList(),
      'heading': heading,
      'logoImage': logoImage,
      'logoImageDark': logoImageDark,
      'description': description,
    };
  }
}
