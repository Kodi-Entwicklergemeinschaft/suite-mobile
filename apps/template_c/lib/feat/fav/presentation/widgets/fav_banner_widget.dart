import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:theme/theme.dart';

class FavBannerWidget extends StatelessWidget {
  const FavBannerWidget({
    super.key,
    required this.badge,
    required this.tag,
    required this.descriptionHighlight,
    this.descriptionMiddle,
    this.descriptionHighlight2,
    required this.descriptionSuffix,
    this.actionText,
    this.onActionTap,
  });

  /// Badge widget placed top-left, partially outside the card.
  /// Pass a pre-built widget (e.g. [CommonImage] or a styled [Container]).
  final Widget badge;

  final String tag;
  final String descriptionHighlight;
  final String? descriptionMiddle;
  final String? descriptionHighlight2;
  final String descriptionSuffix;

  /// Link row under the description. Null or empty hides the row and makes
  /// the banner purely informational (no tap target).
  final String? actionText;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final action = actionText;
    final hasAction = action != null && action.isNotEmpty;
    final baseFamily = Theme.of(context).textTheme.bodyMedium?.fontFamily;

    TextStyle spanStyle(Color color, FontWeight weight) {
      final resolvedFamily =
          FontResolver.resolveVariantFamily(baseFamily, weight) ?? baseFamily;
      return TextStyle(
        fontWeight: weight,
        fontSize: 20.sp,
        height: 1.2,
        fontFamily: resolvedFamily,
        color: color,
      );
    }

    return GestureDetector(
      onTap: hasAction ? onActionTap : null,
      child: Padding(
        padding: EdgeInsets.only(top: 40.h, bottom: 24.h),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Tag pill (right-aligned)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.4.w,
                        vertical: 3.1.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(9999.r),
                      ),
                      child: CommonText(
                        titleText: tag,
                        textStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.sp,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  // Description with highlighted phrase(s)
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: descriptionHighlight,
                          style: spanStyle(
                            Theme.of(context).colorScheme.secondary,
                            FontWeight.w700,
                          ),
                        ),
                        if (descriptionMiddle != null)
                          TextSpan(
                            text: descriptionMiddle,
                            style: spanStyle(Colors.white, FontWeight.w700),
                          ),
                        if (descriptionHighlight2 != null)
                          TextSpan(
                            text: descriptionHighlight2,
                            style: spanStyle(
                              Theme.of(context).colorScheme.secondary,
                              FontWeight.w700,
                            ),
                          ),
                        TextSpan(
                          text: descriptionSuffix,
                          style: spanStyle(Colors.white, FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  if (hasAction) ...[
                    SizedBox(height: 20.h),
                    // Action row
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CommonText(
                          titleText: action,
                          textStyle: TextStyle(
                            fontWeight: FontWeight.w500,
                            fontSize: 16.sp,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        SvgPicture.asset(
                          'assets/icons/arrow_icon.svg',
                          width: 20.w,
                          height: 20.h,
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            // Badge positioned top-left, partially outside the card
            Positioned(left: 16.w, top: -32.h, child: badge),
          ],
        ),
      ),
    );
  }
}
