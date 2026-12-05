import 'package:flutter/material.dart';
import 'package:locale/locale.dart';
import 'package:onboarding/presentation/utils/onboarding_scale.dart';

class OnboardingPageIndicator extends StatelessWidget {
  final int count;
  final int currentIndex;

  /// Dot color. Host app decides which theme color this should be; falls
  /// back to `colorScheme.primary` when null.
  final Color? color;

  const OnboardingPageIndicator({
    super.key,
    required this.count,
    required this.currentIndex,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor = color ?? Theme.of(context).colorScheme.primary;
    return Semantics(
      label: 'onboarding_page_indicator'.tr
          .replaceAll('{current}', '${currentIndex + 1}')
          .replaceAll('{total}', '$count'),
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(count, (index) {
            final isActive = index == currentIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.symmetric(horizontal: 3.w),
              width: 8.r,
              height: 8.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive
                    ? resolvedColor
                    : resolvedColor.withValues(alpha: 0.25),
              ),
            );
          }),
        ),
      ),
    );
  }
}
