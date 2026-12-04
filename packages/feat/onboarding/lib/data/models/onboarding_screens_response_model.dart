import 'package:network/network.dart';
import 'onboarding_screen_model.dart';

class OnboardingScreensResponseModel
    implements BaseModel<OnboardingScreensResponseModel> {
  final List<OnboardingScreenModel> screens;

  OnboardingScreensResponseModel({this.screens = const []});

  @override
  OnboardingScreensResponseModel fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    return OnboardingScreensResponseModel(
      screens:
          (data['screens'] as List?)
              ?.map(
                (e) =>
                    OnboardingScreenModel().fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {'screens': screens.map((e) => e.toJson()).toList()};
  }
}
