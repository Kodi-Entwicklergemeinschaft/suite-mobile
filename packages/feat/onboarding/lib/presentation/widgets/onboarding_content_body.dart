import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:onboarding/data/models/onboarding_screen_model.dart';
import 'package:onboarding/presentation/utils/onboarding_dark_assets.dart';
import 'package:onboarding/presentation/utils/onboarding_scale.dart';
import 'onboarding_description_html.dart';
import 'onboarding_header.dart';
import 'onboarding_image_carousel.dart';

class OnboardingContentBody extends StatelessWidget {
  final OnboardingScreenModel screen;

  const OnboardingContentBody({super.key, required this.screen});

  @override
  Widget build(BuildContext context) {
    // The intro screen (no image) is mostly text, so it gets a larger type
    // size than screens that share space with an image carousel.
    final images = screen.imagesFor(
      dark: OnboardingDarkAssetsScope.isDarkOf(context),
    );
    final isIntro = images.isEmpty;

    final headerAndDescription = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          child: OnboardingHeader(
            screen: screen,
            showDescription: false,
            headingFontSize: isIntro ? 34 : 28,
          ),
        ),
        if (screen.description.isNotEmpty) ...[
          SizedBox(height: 4.h),
          HtmlContentWidget(
            htmlContent: joinDescriptionAsHtml(screen.description),
            fontSize: isIntro ? 20.sp : 16.sp,
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            textAlign: TextAlign.center,
            enableExpand: false,
            preserveCmsFormatting: true,
            linkColor: descriptionLinkColor(context),
          ),
        ],
      ],
    );

    // No image: center the heading/description in the available space
    // instead of leaving them pinned near the top — nudged slightly below
    // dead-center so it doesn't sit flush with the logo above it.
    if (isIntro) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Align(
              alignment: const Alignment(0, 0.15),
              child: headerAndDescription,
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(height: 12.h),
          headerAndDescription,
          SizedBox(height: 24.h),
          OnboardingImageCarousel(images: images),
        ],
      ),
    );
  }
}
