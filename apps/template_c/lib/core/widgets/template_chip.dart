import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:template_c/core/utils/template_c_colors.dart';

/// Size settings of a [TemplateChip]. Shared between the chip and
/// [TemplateChip.measureWidth] so measured widths always match the render.
class TemplateChipMetrics {
  final double horizontalPadding;
  final double iconGap;
  final double fontSize;

  const TemplateChipMetrics({
    this.horizontalPadding = 18,
    this.iconGap = 6,
    this.fontSize = 14,
  });

  static const regular = TemplateChipMetrics();

  /// Tighter chips used where many labels are packed side by side.
  static const compact = TemplateChipMetrics(
    horizontalPadding: 10,
    iconGap: 4,
    fontSize: 13,
  );
}

class TemplateChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback? onTap;
  final Widget? prefixIcon;
  final double? height;
  final TemplateChipMetrics metrics;

  const TemplateChip({
    super.key,
    required this.label,
    this.isActive = false,
    this.onTap,
    this.prefixIcon,
    this.height = 42,
    this.metrics = TemplateChipMetrics.regular,
  });

  static TextStyle _labelStyle(
    BuildContext context,
    bool isActive,
    double fontSize,
  ) => TextStyle(
    fontSize: fontSize.sp,
    fontWeight: FontWeight.w600,
    color: isActive
        ? Theme.of(context).colorScheme.onSecondary
        : Theme.of(context).textTheme.bodyMedium?.color,
  );

  /// Rendered width of a chip with [label], used to lay chips out in rows
  /// before building them. Must mirror the paddings/border in [build].
  static double measureWidth(
    BuildContext context, {
    required String label,
    double? prefixIconSize,
    TemplateChipMetrics metrics = TemplateChipMetrics.regular,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: CommonText.resolveStyle(
          context,
          _labelStyle(context, false, metrics.fontSize),
        ),
      ),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final textWidth = painter.width.ceilToDouble();
    painter.dispose();

    final iconWidth = prefixIconSize == null
        ? 0.0
        : prefixIconSize + metrics.iconGap.w;
    return textWidth + iconWidth + 2 * metrics.horizontalPadding.w + 2 * 1.w;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: (height ?? 42).h),
        padding: EdgeInsets.symmetric(
          horizontal: metrics.horizontalPadding.w,
          vertical: 10.h,
        ),
        decoration: BoxDecoration(
          color: isActive
              ? Theme.of(context).colorScheme.secondary
              : context.templateColors.chipBg,
          borderRadius: BorderRadius.circular(100.r),
          border: Border.all(
            color: Theme.of(context).dividerTheme.color!,
            width: 1.w,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (prefixIcon != null) ...[
              prefixIcon!,
              SizedBox(width: metrics.iconGap.w),
            ],
            Flexible(
              child: CommonText(
                titleText: label,
                textStyle: _labelStyle(context, isActive, metrics.fontSize),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
