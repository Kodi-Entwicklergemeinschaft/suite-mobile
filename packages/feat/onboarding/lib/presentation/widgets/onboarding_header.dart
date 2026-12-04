import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:locale/locale.dart';
import 'package:onboarding/data/models/onboarding_screen_model.dart';
import 'package:onboarding/presentation/utils/onboarding_dark_assets.dart';
import 'package:onboarding/presentation/utils/onboarding_scale.dart';

/// Logo + heading + description block shared across all onboarding
/// screen types. `logoImage` renders via [OnboardingLogo] (full width,
/// aspect-ratio height, not cropped). [CommonImage] falls back to its own placeholder asset when
/// null/empty, so the logo slot never disappears (e.g. when the theme-config
/// API hasn't loaded yet).
///
/// [showDescription] lets a caller (e.g. the consent screen, which places
/// the image between heading and description) render the description
/// separately via [OnboardingDescription] instead.
class OnboardingHeader extends StatelessWidget {
  final OnboardingScreenModel screen;
  final bool showDescription;

  final FontWeight headingFontWeight;
  final double headingFontSize;

  const OnboardingHeader({
    super.key,
    required this.screen,
    this.showDescription = true,
    this.headingFontWeight = FontWeight.bold,
    this.headingFontSize = 28,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        OnboardingLogo(
          imagePath:
              screen.logoFor(
                dark: OnboardingDarkAssetsScope.isDarkOf(context),
              ) ??
              '',
          height: screen.logoHeight,
        ),
        SizedBox(height: 12.h),
        if (screen.heading != null && screen.heading!.isNotEmpty)
          CommonText(
            titleText: screen.heading!,
            isHeader: true,
            textAlign: TextAlign.center,
            textStyle: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: headingFontWeight,
              fontSize: headingFontSize.sp,
            ),
          ),
        if (showDescription && screen.description.isNotEmpty) ...[
          SizedBox(height: 12.h),
          OnboardingDescription(description: screen.description),
        ],
      ],
    );
  }
}

/// Onboarding logo: full screen width minus horizontal padding, with the
/// height derived from the image's own aspect ratio (no fixed height, no
/// crop). A CMS logo may be round, square or a wide wordmark. When [height]
/// is given the logo sits in a box of that height and the available width and
/// is scaled to fit it: whichever side fills first, the other is not
/// stretched (no crop).
class OnboardingLogo extends StatelessWidget {
  final String imagePath;
  final double? height;

  const OnboardingLogo({super.key, required this.imagePath, this.height});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: CommonImage(
        imagePath: imagePath,
        width: double.infinity,
        height: height,
        fit: BoxFit.contain,
        label: 'onboarding_logo_image'.tr,
      ),
    );
  }
}

/// Renders a screen's `description` — a single centered line, or a
/// left-aligned bullet list when there's more than one entry.
class OnboardingDescription extends StatelessWidget {
  final List<String> description;

  const OnboardingDescription({super.key, required this.description});

  @override
  Widget build(BuildContext context) {
    if (description.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);

    if (description.length == 1) {
      return CommonText(
        titleText: description.first,
        textAlign: TextAlign.center,
        textStyle: theme.textTheme.bodyMedium?.copyWith(fontSize: 16.sp),
      );
    }

    final textStyle = theme.textTheme.bodyMedium?.copyWith(fontSize: 16.sp);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: description
          .map(
            (line) => Padding(
              padding: EdgeInsets.only(bottom: 4.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: CommonText(titleText: '• ', textStyle: textStyle),
                  ),
                  Expanded(
                    child: CommonText(titleText: line, textStyle: textStyle),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}
