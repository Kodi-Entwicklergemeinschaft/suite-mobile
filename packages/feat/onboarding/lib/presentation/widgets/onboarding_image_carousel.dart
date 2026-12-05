import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:theme/theme.dart';
import 'package:locale/locale.dart';
import 'package:onboarding/presentation/utils/onboarding_scale.dart';

/// Renders a screen's `image[]` slides. A single image is shown directly;
/// multiple images get their own swipeable carousel with dot indicators.
///
/// Sized via [aspectRatio] rather than a fixed height so the image scales
/// with the available width instead of fighting the user's text-scale
/// setting (a fixed px height doesn't leave room when text grows).
class OnboardingImageCarousel extends StatefulWidget {
  final List<String> images;
  final double aspectRatio;

  const OnboardingImageCarousel({
    super.key,
    required this.images,
    this.aspectRatio = 1,
  });

  @override
  State<OnboardingImageCarousel> createState() =>
      _OnboardingImageCarouselState();
}

class _OnboardingImageCarouselState extends State<OnboardingImageCarousel> {
  final _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) return const SizedBox.shrink();

    if (widget.images.length == 1) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16.r),
          child: AspectRatio(
            aspectRatio: widget.aspectRatio,
            child: CommonImage(
              imagePath: widget.images.first,
              fit: BoxFit.cover,
              label: 'onboarding_screen_image'.tr,
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16.r),
            child: AspectRatio(
              aspectRatio: widget.aspectRatio,
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.images.length,
                itemBuilder: (context, index) => CommonImage(
                  imagePath: widget.images[index],
                  fit: BoxFit.cover,
                  label: 'onboarding_carousel_image'.tr
                      .replaceAll('{current}', '${index + 1}')
                      .replaceAll('{total}', '${widget.images.length}'),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: 12.h),
        // Reads the controller's own page position directly instead of
        // tracking it in a separate `_index` field same
        // reasoning as PageIndicatorDots (see
        // common_components/../page_indicator_dots.dart), just inlined here
        // since the dots need a variable width (20.w active, 6.w inactive)
        // that widget doesn't support.
        ListenableBuilder(
          listenable: _pageController,
          builder: (context, _) {
            final index = _pageController.hasClients
                ? (_pageController.page?.round() ?? 0)
                : 0;
            return Semantics(
              label: 'onboarding_carousel_image'.tr
                  .replaceAll('{current}', '${index + 1}')
                  .replaceAll('{total}', '${widget.images.length}'),
              child: ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(widget.images.length, (i) {
                    final isActive = i == index;
                    final dotColor =
                        context.featureColors.selected ??
                        Theme.of(context).colorScheme.primary;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: EdgeInsets.symmetric(horizontal: 4.w),
                      width: isActive ? 20.w : 6.w,
                      height: 6.h,
                      decoration: BoxDecoration(
                        color: isActive
                            ? dotColor
                            : dotColor.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(3.r),
                      ),
                    );
                  }),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
