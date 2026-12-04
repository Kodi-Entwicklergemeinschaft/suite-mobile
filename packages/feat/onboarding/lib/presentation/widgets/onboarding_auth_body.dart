import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:onboarding/data/models/onboarding_screen_model.dart';
import 'package:onboarding/presentation/utils/onboarding_button_metrics.dart';
import 'package:onboarding/presentation/utils/onboarding_dark_assets.dart';
import 'package:onboarding/presentation/utils/onboarding_scale.dart';
import 'onboarding_description_html.dart';
import 'onboarding_header.dart';
import 'onboarding_image_carousel.dart';

class OnboardingAuthBody extends StatelessWidget {
  final OnboardingScreenModel screen;
  final VoidCallback onSignIn;
  final VoidCallback onSignUp;

  /// Fill color for the sign-in button. Host app decides which theme color
  /// this should be; falls back to [AppButton]'s own default when null.
  final Color? signInColor;

  /// Outline/text color for the sign-up button. Same rationale as
  /// [signInColor].
  final Color? signUpColor;

  const OnboardingAuthBody({
    super.key,
    required this.screen,
    required this.onSignIn,
    required this.onSignUp,
    this.signInColor,
    this.signUpColor,
  });

  @override
  Widget build(BuildContext context) {
    final images = screen.imagesFor(
      dark: OnboardingDarkAssetsScope.isDarkOf(context),
    );
    final hasImage = images.isNotEmpty;

    final buttons = [
      if (screen.signinButton != null)
        SizedBox(
          width: double.infinity,
          child: AppButton(
            screen.signinButton!.label,
            mainAxisSize: MainAxisSize.max,
            height: OnboardingButtonMetrics.height,
            fontSize: OnboardingButtonMetrics.fontSize,
            backgroundColor: signInColor,
            onPressed: onSignIn,
          ),
        ),
      if (screen.signinButton != null && screen.signupButton != null)
        SizedBox(height: 12.h),
      if (screen.signupButton != null)
        SizedBox(
          width: double.infinity,
          child: AppButton(
            screen.signupButton!.label,
            type: ButtonType.outline,
            mainAxisSize: MainAxisSize.max,
            height: OnboardingButtonMetrics.height,
            fontSize: OnboardingButtonMetrics.fontSize,
            backgroundColor: signUpColor,
            onPressed: onSignUp,
          ),
        ),
    ];

    // With an image, the content can outgrow a fixed half-screen split, so
    // everything (including the buttons) scrolls together instead of being
    // pinned to a separate Expanded/Align section.
    if (hasImage) {
      return SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(height: 24.h),
            OnboardingHeader(screen: screen, showDescription: false),
            if (screen.description.isNotEmpty) ...[
              SizedBox(height: 12.h),
              _buildDescription(context),
            ],
            SizedBox(height: 24.h),
            OnboardingImageCarousel(images: images),
            SizedBox(height: 32.h),
            ...buttons,
            SizedBox(height: 24.h),
          ],
        ),
      );
    }

    // No image — same scrolling shape as the hasImage case, so a long
    // description (with two buttons taking extra space) is never clipped by
    // a fixed 50/50 split between content and buttons.
    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(height: 24.h),
          OnboardingHeader(screen: screen, showDescription: false),
          if (screen.description.isNotEmpty) ...[
            SizedBox(height: 12.h),
            _buildDescription(context),
          ],
          SizedBox(height: 32.h),
          ...buttons,
          SizedBox(height: 24.h),
        ],
      ),
    );
  }

  Widget _buildDescription(BuildContext context) {
    return HtmlContentWidget(
      htmlContent: joinDescriptionAsHtml(screen.description),
      fontSize: 16.sp,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      textAlign: TextAlign.center,
      enableExpand: false,
      preserveCmsFormatting: true,
      linkColor: descriptionLinkColor(context),
    );
  }
}
