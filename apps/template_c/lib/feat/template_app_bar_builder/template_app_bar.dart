import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:template_c/core/widgets/app_back_button.dart';
import 'package:template_c/core/widgets/app_bar_profile_pill.dart';
import 'package:locale/localizations.dart';

class TemplateAppBar extends BaseStatelessWidget
    implements PreferredSizeWidget {
  const TemplateAppBar({
    super.key,
    this.title,
    this.onProfileTap,
    this.showBackButton = false,
  });

  /// Falls back to the waste calendar title when null.
  final String? title;
  final VoidCallback? onProfileTap;

  /// Shows a leading back arrow. Set when the screen was pushed as a route
  /// (e.g. from a push notification) rather than shown as a bottom-nav tab,
  /// since a pushed screen has no menu bar to leave it with.
  final bool showBackButton;

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight + 1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: topPadding),
        SizedBox(
          height: kToolbarHeight,
          child: Padding(
            // AppBackButton brings its own 16.w left inset.
            padding: EdgeInsets.only(
              left: showBackButton ? 0 : 18.w,
              right: 18.w,
            ),
            child: Row(
              children: [
                if (showBackButton) ...[
                  const AppBackButton(),
                  SizedBox(width: 12.w),
                ],
                Expanded(
                  child: CommonText(
                    titleText: title ?? 'waste_calendar_title'.tr,
                    textStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 24.sp,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AppBarProfilePill(onTap: onProfileTap),
              ],
            ),
          ),
        ),
        const Divider(height: 1, thickness: 1),
      ],
    );
  }
}
