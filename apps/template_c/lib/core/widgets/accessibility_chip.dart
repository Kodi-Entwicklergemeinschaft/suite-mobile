import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:locale/localizations.dart';
import 'package:template_c/core/utils/template_c_colors.dart';
import 'package:template_c/feat/listing/data/models/listing_accessibility_model.dart';

/// Pill showing one accessibility fact as icon + label (prototype style).
///
/// Availability is conveyed by the backend-supplied icon (check / cross /
/// globe), never by colour or a "Yes"/"No" text, and screen readers get a
/// full sentence such as "Accessible toilet: available".
class AccessibilityChip extends StatelessWidget {
  final ListingAccessibilityModel feature;

  const AccessibilityChip({super.key, required this.feature});

  String get _semanticLabel {
    final name = feature.name?.trim() ?? '';
    final available = feature.isAvailable;
    if (available != null) {
      final state = available
          ? 'accessibility_available'.tr
          : 'accessibility_not_available'.tr;
      return '${feature.displayLabel}: $state';
    }
    final label = feature.displayLabel;
    return name.isNotEmpty && name != label ? '$name: $label' : label;
  }

  /// Used when the backend sent no icon or it failed to load.
  IconData get _fallbackIcon => switch (feature.isAvailable) {
    true => Icons.check_circle_outline,
    false => Icons.highlight_off,
    null => Icons.language,
  };

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final contentColor = isDark
        ? TemplateCColors.textDescriptionLight
        : TemplateCColors.textDescriptionDark;
    final iconSize = 18.w;
    final fallback = Icon(_fallbackIcon, size: iconSize, color: contentColor);
    final iconUrl = feature.icon;

    return Semantics(
      container: true,
      label: _semanticLabel,
      excludeSemantics: true,
      child: Container(
        height: 42.h,
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: isDark
              ? TemplateCColors.darkModeChipBg
              : TemplateCColors.lightModeBackground,
          borderRadius: BorderRadius.circular(100.r),
          border: Border.all(
            color: Theme.of(context).dividerTheme.color!,
            width: 1.w,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (iconUrl?.isNotEmpty == true)
              SvgPicture.network(
                iconUrl!,
                width: iconSize,
                height: iconSize,
                colorFilter: ColorFilter.mode(contentColor, BlendMode.srcIn),
                placeholderBuilder: (_) =>
                    SizedBox(width: iconSize, height: iconSize),
                errorBuilder: (_, _, _) => fallback,
              )
            else
              fallback,
            SizedBox(width: 8.w),
            Flexible(
              child: CommonText(
                titleText: feature.displayLabel,
                textStyle: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w500,
                  overflow: TextOverflow.ellipsis,
                  color: contentColor,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
