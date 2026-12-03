import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:theme/theme.dart';
import 'common_text.dart';

class DropdownWidget<T> extends StatefulWidget {
  final String? label;
  final T? value;
  final List<T> items;
  final String Function(T) itemLabel;
  final Function(T?) onChanged;
  final String? hint;
  final Color? backgroundColor;
  final Color? borderColor;
  final double? borderWidth;
  final Color? textColor;
  final Color? iconColor;
  final double borderRadius;
  final bool showBorder;
  final double? height;
  final EdgeInsets? padding;
  final Widget? suffixIcon;
  final TextStyle? textStyle;
  final Color? dropdownBackgroundColor;
  final Color? hintTextColor;
  final double? hintFontSize;
  final FontWeight? hintFontWeight;

  const DropdownWidget({
    super.key,
    this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    required this.onChanged,
    this.hint,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth,
    this.textColor,
    this.iconColor,
    this.borderRadius = 4.0,
    this.showBorder = true,
    this.height,
    this.padding,
    this.suffixIcon,
    this.textStyle,
    this.dropdownBackgroundColor,
    this.hintTextColor,
    this.hintFontSize,
    this.hintFontWeight,
  });

  @override
  State<DropdownWidget<T>> createState() => _DropdownWidgetState<T>();
}

class _DropdownWidgetState<T> extends State<DropdownWidget<T>> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final featureColors = context.featureColors;
    final bgColor = widget.backgroundColor ?? context.featureSurface;
    // Neutral by default — an idle, unselected dropdown shouldn't render in
    // the brand/accent color, or it reads as "focused" with nothing picked.
    final bColor = widget.borderColor ?? colors.outlineVariant;
    final tColor = widget.textColor ?? colors.onSurface;
    final iColor = widget.iconColor ?? featureColors.accent ?? colors.primary;

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: bgColor,
        border: widget.showBorder
            ? Border.all(color: bColor, width: (widget.borderWidth ?? 1.0).w)
            : null,
        borderRadius: BorderRadius.circular(widget.borderRadius.r),
      ),
      child: Padding(
        padding: widget.padding ?? EdgeInsets.symmetric(horizontal: 12.w),
        child: DropdownButton<T>(
          value: widget.value,
          isExpanded: true,
          dropdownColor:
              widget.dropdownBackgroundColor ?? featureColors.surface,
          underline: SizedBox.shrink(),
          hint: widget.hint != null
              ? Text(
                  widget.hint!,
                  style: TextStyle(
                    color:
                        widget.hintTextColor ?? tColor.withValues(alpha: 0.6),
                    fontSize: widget.hintFontSize ?? 14.sp,
                    fontWeight: widget.hintFontWeight ?? FontWeight.bold,
                  ),
                )
              : null,
          icon: widget.suffixIcon ??
              Icon(Icons.arrow_drop_down, color: iColor, size: 24),
          iconSize: 24,
          style: widget.textStyle ??
              TextStyle(
                color: tColor,
                fontSize: 14.sp,
                fontWeight: FontWeight.bold,
              ),
          items: widget.items.map((T item) {
            return DropdownMenuItem<T>(
              value: item,
              child: CommonText(
                titleText: widget.itemLabel(item),
                textStyle: widget.textStyle ??
                    TextStyle(
                      color: tColor,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            );
          }).toList(),
          onChanged: widget.onChanged,
        ),
      ),
    );
  }
}
