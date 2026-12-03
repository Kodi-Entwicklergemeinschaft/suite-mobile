import 'dart:math' as math;

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/localizations.dart';
import 'package:template_c/core/utils/listing_utils.dart';
import 'package:template_c/core/utils/template_c_colors.dart';
import 'package:theme/theme.dart';

void showOrganizerUnsubscribeSheet(
  BuildContext context, {
  required String name,
  required String? category,
  required String? logoUrl,
  required VoidCallback onConfirmUnsubscribe,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    useRootNavigator: true,
    builder: (_) => _OrganizerUnsubscribeSheet(
      name: name,
      category: category,
      logoUrl: logoUrl,
      onConfirmUnsubscribe: onConfirmUnsubscribe,
    ),
  );
}

class _OrganizerUnsubscribeSheet extends StatelessWidget {
  final String name;
  final String? category;
  final String? logoUrl;
  final VoidCallback onConfirmUnsubscribe;

  const _OrganizerUnsubscribeSheet({
    required this.name,
    required this.category,
    required this.logoUrl,
    required this.onConfirmUnsubscribe,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaceColor = context.templateColors.surfaceBg;
    final dividerColor = theme.dividerTheme.color ?? theme.dividerColor;
    final textColor = theme.extension<AppTextColors>()!.normal;
    final hasLogo = logoUrl != null && logoUrl!.isNotEmpty;
    final initials = nameInitials(name);
    final displayInitials = initials.isNotEmpty
        ? initials
        : name[0].toUpperCase();
    final chipBg = context.templateColors.chipBg;

    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: 24.w,
        right: 24.w,
        // Same gap as the sides, but never under the home indicator.
        bottom: math.max(24.w, bottomInset),
      ),
      child: Container(
        width: 345.w,
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(36.r),
          border: Border.all(color: dividerColor, width: 1.w),
        ),
        padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 36.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 36.w,
              height: 6.h,
              decoration: BoxDecoration(
                color: TemplateCColors.textDescriptionLight,
                borderRadius: BorderRadius.circular(100.r),
              ),
            ),
            SizedBox(height: 32.h),

            // Avatar
            Container(
              width: 64.w,
              height: 64.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: dividerColor, width: 1.w),
              ),
              child: ClipOval(
                child: hasLogo
                    ? CommonImage(
                        imagePath: logoUrl!,
                        fit: BoxFit.cover,
                        width: 64.w,
                        height: 64.w,
                      )
                    : ColoredBox(
                        color: chipBg,
                        child: Center(
                          child: CommonText(
                            titleText: displayInitials,
                            textStyle: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 18.sp,
                              color: textColor,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
            SizedBox(height: 8.h),

            // Name
            CommonText(
              titleText: name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              textStyle: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 17.sp,
                letterSpacing: 0.34,
                color: textColor,
              ),
            ),

            // Category
            if (category != null && category!.isNotEmpty) ...[
              SizedBox(height: 4.h),
              CommonText(
                titleText: category!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                textStyle: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14.sp,
                  letterSpacing: 0.28,
                  color: textColor,
                ),
              ),
            ],

            SizedBox(height: 32.h),

            // Unsubscribe button
            GestureDetector(
              onTap: () {
                Navigator.of(context).pop();
                onConfirmUnsubscribe();
              },
              child: Container(
                height: 46.h,
                padding: EdgeInsets.symmetric(horizontal: 18.w),
                decoration: BoxDecoration(
                  color: TemplateCColors.buttonRed,
                  borderRadius: BorderRadius.circular(100.r),
                ),
                child: Center(
                  widthFactor: 1,
                  child: CommonText(
                    titleText: 'organizer_unsubscribe_confirm'.tr,
                    textStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.sp,
                      color: TemplateCColors.textAndIconWhite,
                    ),
                  ),
                ),
              ),
            ),

            SizedBox(height: 18.h),

            // Cancel text
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: CommonText(
                titleText: 'cancel'.tr,
                textStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.sp,
                  color: TemplateCColors.subHeadingGrey,
                  decoration: TextDecoration.underline,
                  decorationColor: TemplateCColors.subHeadingGrey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
