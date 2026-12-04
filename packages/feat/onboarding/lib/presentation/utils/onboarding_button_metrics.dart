import 'package:onboarding/presentation/utils/onboarding_scale.dart';

/// Button label size/height shared by every onboarding and login/registration
/// button. [AppButton]'s own default (14.sp) is too small for accessibility
/// guidance, and it is shared with other features, so the larger size is
/// passed explicitly here rather than changed in the common component.
class OnboardingButtonMetrics {
  OnboardingButtonMetrics._();

  static double get fontSize => 20.sp;
  // Minimum height only: AppButton grows past it to fit the label.
  static double get height => 42.h;
}
