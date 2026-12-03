import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/locale.dart';
import 'package:theme/theme.dart';

import 'contrast_text_selection_toolbar.dart';

class CommonTextField extends StatefulWidget {
  final String? label;
  final Color? fillColor;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final String? Function(String?)? validator;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final FocusNode? focusNode;
  final Color? hintTextColor;
  final Color? labelTextColor;
  final bool readOnly;
  final Color? focusColor;
  final ValueChanged<String>? onChanged;
  final String? hintText;
  final int maxLines;
  final int minLines;
  final InputDecoration? decoration;
  final bool filled;
  final bool showBorder;
  final Color? borderColor;
  final double? borderWidth;
  final double borderRadius;
  final bool isDense;
  final EdgeInsets? contentPadding;
  final bool showClearButton;
  final Iterable<String>? autofillHints;
  final VoidCallback? onTap;
  final ValueChanged<String>? onSubmitted;
  final double? labelFontSize;
  final double? hintFontSize;
  final FontWeight? labelFontWeight;
  final FontWeight? hintFontWeight;
  final AutovalidateMode autovalidateMode;
  final Color? textColor;
  final Color? cursorColor;
  final double? textFontSize;
  final FontWeight? textFontWeight;
  final String? textFontFamily;

  const CommonTextField({
    super.key,
    this.label,
    this.fillColor,
    this.controller,
    this.keyboardType = TextInputType.text,
    this.textInputAction,
    this.obscureText = false,
    this.validator,
    this.prefixIcon,
    this.suffixIcon,
    this.focusNode,
    this.hintTextColor,
    this.labelTextColor,
    this.readOnly = false,
    this.focusColor,
    this.onChanged,
    this.hintText,
    this.maxLines = 1,
    this.minLines = 1,
    this.decoration,
    this.filled = false,
    this.showBorder = true,
    this.borderColor,
    this.borderWidth,
    this.borderRadius = 5,
    this.isDense = true,
    this.contentPadding,
    this.showClearButton = true,
    this.autofillHints,
    this.onTap,
    this.onSubmitted,
    this.labelFontSize,
    this.hintFontSize,
    this.labelFontWeight,
    this.hintFontWeight,
    this.autovalidateMode = AutovalidateMode.onUnfocus,
    this.textColor,
    this.cursorColor,
    this.textFontSize,
    this.textFontWeight,
    this.textFontFamily,
  });

  @override
  State<CommonTextField> createState() => _CommonTextFieldState();
}

class _CommonTextFieldState extends State<CommonTextField> {
  Widget? _buildSuffixWidget() {
    final widgets = <Widget>[];

    // Add custom suffix icon if provided (e.g., password visibility)
    if (widget.suffixIcon != null) {
      widgets.add(widget.suffixIcon!);
    }

    // Add clear button if enabled, not read-only, and text exists
    if (widget.showClearButton &&
        !widget.readOnly &&
        widget.controller != null &&
        widget.controller!.text.isNotEmpty) {
      widgets.add(
        GestureDetector(
          onTap: () {
            widget.controller!.clear();
            if (widget.onChanged != null) {
              widget.onChanged!('');
            }
            setState(() {});
          },
          child: Icon(
            Icons.clear,
            size: 20.r,
            color: widget.textColor ?? Theme.of(context).colorScheme.onSurface,
          ),
        ),
      );
    }

    if (widgets.isEmpty) return null;

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ...widgets,
        SizedBox(width: 12.w),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final baseFamily = theme.textTheme.bodyMedium?.fontFamily;
    final labelFontWeight = widget.labelFontWeight ?? FontWeight.w700;
    final hintFontWeight = widget.hintFontWeight ?? FontWeight.w300;
    final labelFamily =
        FontResolver.resolveVariantFamily(baseFamily, labelFontWeight) ??
            baseFamily;
    final hintFamily =
        FontResolver.resolveVariantFamily(baseFamily, hintFontWeight) ??
            baseFamily;

    final bgColor = widget.fillColor ?? colors.surface;
    final txtColor = widget.textColor ?? colors.onSurface;
    final hintColor =
        widget.hintTextColor ?? colors.onSurface.withValues(alpha: 0.6);
    final labelColor = widget.labelTextColor ?? colors.inverseSurface;
    final fcColor = widget.focusColor ?? colors.primary;
    final bColor = widget.borderColor ?? colors.inverseSurface.withOpacity(0.5);
    final bWidth = (widget.borderWidth ?? 1.0).w;

    final borderRadius = BorderRadius.circular(widget.borderRadius.r);
    final focusedBorderRadius = BorderRadius.circular(widget.borderRadius.r);

    final border = OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: widget.showBorder
          ? BorderSide(color: bColor, width: bWidth)
          : BorderSide.none,
    );

    final focusedBorder = OutlineInputBorder(
      borderRadius: focusedBorderRadius,
      borderSide: !widget.showBorder
          ? BorderSide.none
          : widget.focusColor != null
              ? BorderSide(color: fcColor)
              : BorderSide(color: bColor),
    );

    final enabledBorder = OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: widget.showBorder
          ? BorderSide(color: bColor, width: bWidth)
          : BorderSide.none,
    );

    final disabledBorder = OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: widget.showBorder
          ? BorderSide(color: bColor, width: bWidth)
          : BorderSide.none,
    );

    final errorBorder = OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: widget.showBorder
          ? BorderSide(color: colors.error, width: bWidth)
          : BorderSide.none,
    );

    final focusedErrorBorder = OutlineInputBorder(
      borderRadius: borderRadius,
      borderSide: widget.showBorder
          ? BorderSide(color: colors.error, width: 2.w)
          : BorderSide.none,
    );

    // A template's `AppFeatureColors.selected` wins: the contrast guess below
    // reads `surface`, which template_a inverts against the page (dark mode
    // picked navy handles on a navy page). Null keeps the guess.
    final selectionColor = context.featureColors.selected;
    final selectionTheme = contrastSelectionTheme(context, bgColor);

    return TextSelectionTheme(
      data: selectionColor == null
          ? selectionTheme
          : selectionTheme.copyWith(
              selectionColor: selectionColor.withValues(alpha: 0.55),
              selectionHandleColor: selectionColor,
            ),
      child: TextFormField(
        contextMenuBuilder: contrastTextSelectionToolbar,
        controller: widget.controller,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        obscureText: widget.obscureText,
        readOnly: widget.readOnly,
        focusNode: widget.focusNode,
        autovalidateMode: widget.autovalidateMode,
        cursorColor: widget.cursorColor ?? txtColor,
        validator: widget.validator != null
            ? (value) {
                final result = widget.validator!(value);
                return result?.tr;
              }
            : null,
        onChanged: widget.onChanged,
        onTap: widget.onTap,
        onFieldSubmitted: widget.onSubmitted,
        autofillHints: widget.autofillHints,
        textAlignVertical: TextAlignVertical.center,
        maxLines: widget.obscureText ? 1 : widget.maxLines,
        minLines: widget.minLines,
        // Scaled off the field's own text size (falls back to the hint size,
        // the closest signal this widget has to how big the typed value
        // renders) instead of a fixed 12px baseline — that fixed baseline
        // made the cursor look noticeably shorter than the text next to it
        // whenever a caller used a larger font size.
        cursorHeight: ((widget.hintFontSize ?? 14.sp) *
                1.2 *
                MediaQuery.textScalerOf(context).scale(1.0))
            .clamp(12.0, 40.0),
        style: TextStyle(
          color: txtColor,
          fontSize: widget.textFontSize,
          fontWeight: widget.textFontWeight,
          fontFamily: widget.textFontFamily,
        ),
        decoration: widget.decoration ??
            InputDecoration(
              labelText: widget.label,
              hintText: widget.hintText,
              filled: widget.filled,
              fillColor: bgColor,
              prefixIcon: widget.prefixIcon,
              suffixIcon: _buildSuffixWidget(),
              border: border,
              enabledBorder: enabledBorder,
              disabledBorder: disabledBorder,
              focusedBorder: focusedBorder,
              errorBorder: errorBorder,
              focusedErrorBorder: focusedErrorBorder,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              labelStyle: TextStyle(
                color: labelColor,
                fontWeight: labelFontWeight,
                fontFamily: labelFamily,
                fontSize: widget.labelFontSize ?? 20.sp,
              ),
              hintStyle: TextStyle(
                color: hintColor,
                fontWeight: hintFontWeight,
                fontFamily: hintFamily,
                fontSize: widget.hintFontSize ?? 14.sp,
              ),
              isDense: widget.isDense,
              contentPadding: widget.contentPadding ??
                  EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.h),
              // Long translated errors (e.g. the German password-strength
              // message) were cut off at 3 lines on phone widths.
              errorMaxLines: 5,
            ),
      ),
    );
  }
}
