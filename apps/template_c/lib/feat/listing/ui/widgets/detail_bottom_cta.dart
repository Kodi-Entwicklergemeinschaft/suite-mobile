import 'dart:ui';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/localizations.dart';
import 'package:template_c/core/utils/template_c_colors.dart';

/// "Ticket buchen" bar floating at the bottom of the detail page.
///
/// Matches the Figma "Menu List" component: background blur 18, the
/// `fills/nav-bar` fill and top line (shared with the bottom navigation bar
/// via [TemplateCColors]), padding 24/12/24/30, and a 46px pill button with
/// **no shadow**.
/// The app theme gives elevated buttons elevation 1, which drew a faint grey
/// shadow the design doesn't have, so it is switched off here.
class DetailBottomCta extends BaseStatelessWidget {
  final String? registrationUrl;
  final VoidCallback? onTap;

  const DetailBottomCta({super.key, this.registrationUrl, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (registrationUrl?.isNotEmpty != true) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;

    // Same button style as everywhere else, minus the shadow.
    final flatButtonTheme = theme.copyWith(
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: (theme.elevatedButtonTheme.style ?? const ButtonStyle())
            .copyWith(
              elevation: const WidgetStatePropertyAll(0),
              shadowColor: const WidgetStatePropertyAll(Colors.transparent),
            ),
      ),
    );

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18.0, sigmaY: 18.0),
        child: Container(
          padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 30.h),
          decoration: BoxDecoration(
            color: isLight
                ? TemplateCColors.lightModeNavBarFill
                : TemplateCColors.darkModeNavBarFill,
            border: Border(
              top: BorderSide(
                color: isLight
                    ? TemplateCColors.lightModeNavBarStroke
                    : TemplateCColors.darkModeNavBarStroke,
                width: 1.h,
              ),
            ),
          ),
          child: Theme(
            data: flatButtonTheme,
            child: SizedBox(
              width: double.infinity,
              height: 46.h,
              child: AppButton(
                'listing_detail_cta_book_ticket'.tr,
                borderRadius: 100.r,
                onPressed: onTap,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
