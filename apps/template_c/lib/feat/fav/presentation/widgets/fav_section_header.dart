import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:template_c/core/utils/template_c_colors.dart';
import 'package:theme/theme.dart';

class FavSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitleBold;
  final String? subtitleLabel;
  final VoidCallback? onFilterTap;

  const FavSectionHeader({
    super.key,
    required this.title,
    this.subtitleBold,
    this.subtitleLabel,
    this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 20.w, right: 20.w, bottom: 24.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                CommonText(
                  titleText: title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textStyle: TextStyle(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitleBold != null && subtitleLabel != null)
                  Row(
                    children: [
                      CommonText(
                        titleText: '$subtitleBold ',
                        textStyle: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: context.isDarkMode
                              ? TemplateCColors.textDescriptionLight
                              : TemplateCColors.textDescriptionDark,
                        ),
                      ),
                      CommonText(
                        titleText: subtitleLabel!,
                        textStyle: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w400,
                          color: context.isDarkMode
                              ? TemplateCColors.textDescriptionLight
                              : TemplateCColors.textDescriptionDark,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (onFilterTap != null)
            GestureDetector(
              onTap: onFilterTap,
              child: CommonImage(
                imagePath: 'assets/svg/fav_filter.svg',
                color: Theme.of(context).extension<AppTextColors>()?.normal,
              ),
            ),
        ],
      ),
    );
  }
}
