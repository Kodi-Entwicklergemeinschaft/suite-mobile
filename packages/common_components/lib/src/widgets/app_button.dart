import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:theme/theme.dart';
import 'common_text.dart';

enum ButtonType { normal, outline, text }

enum ButtonSize { large, small }

class AppButton extends ConsumerWidget {
  final Function()? onPressed;
  final String text;
  final TextAlign? textAlign;
  final Color? textColor;
  final Color? bgColor;
  final bool loading;
  final bool disabled;
  final ButtonType type;
  final Widget? icon;
  final MainAxisSize mainAxisSize;
  final ButtonSize size;
  final double? width;
  final double? height;
  final double borderRadius;
  final TextOverflow? textOverflow;
  final FontWeight? fontWeight;
  final double? fontSize;
  final Color? disabledBackgroundColor;
  final Color? backgroundColor;
  final Color? disabledTextColor;

  /// Spinner color while [loading]. Null keeps the default (`onPrimary` on a
  /// normal button, the outline/fill color otherwise).
  final Color? loaderColor;

  const AppButton(
    this.text, {
    super.key,
    this.textAlign,
    this.onPressed,
    this.icon,
    this.textColor,
    this.bgColor,
    this.loading = false,
    this.disabled = false,
    this.type = ButtonType.normal,
    this.mainAxisSize = MainAxisSize.min,
    this.size = ButtonSize.large,
    this.width,
    this.height,
    this.borderRadius = 8.0,
    this.textOverflow,
    this.fontWeight,
    this.fontSize,
    this.disabledBackgroundColor,
    this.backgroundColor,
    this.disabledTextColor,
    this.loaderColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appTheme = ref.watch(appThemeProvider);
    final fontLightColor = appTheme.colors.fontLight;

    final VoidCallback? pressCallback = disabled || loading || onPressed == null
        ? null
        : () {
            // Unfocus any active text field to hide keyboard
            FocusManager.instance.primaryFocus?.unfocus();
            onPressed!();
          };

    Size buttonSize = Size(width ?? 64.0.w, height ?? 38.0.h);
    if (size == ButtonSize.small) {
      buttonSize = Size(width ?? 64.0.w, height ?? 36.0.h);
    }

    final featureColors = context.featureColors;

    final resolvedTextColor = disabled
        ? (disabledTextColor ??
            (type == ButtonType.normal
                // Disabled `normal` buttons fall back to colorScheme.surface as
                // their background (see disabledBackgroundColor below), which is
                // light in light mode — fontLightColor (always white) would be
                // invisible against it, so derive a contrasting disabled color
                // instead of hardcoding white.
                ? (featureColors.disabledForeground ??
                    colorScheme.onSurface.withValues(alpha: 0.38))
                : textColor ?? (backgroundColor ?? colorScheme.primary)))
        : textColor ??
            ((type == ButtonType.normal)
                ? fontLightColor
                : (backgroundColor ?? colorScheme.primary));

    // A loading button is disabled only to block taps, so it keeps its normal
    // fill. Falling back to colorScheme.surface made it light in the dark
    // theme, hiding the (onPrimary-colored) spinner.
    final loadingBackground = loading && !disabled
        ? (bgColor ?? backgroundColor ?? colorScheme.primary)
        : (featureColors.disabledFill ?? colorScheme.surface);

    final labelStyle = theme.textTheme.labelLarge!;
    const buttonFontWeight = FontWeight.bold;
    // The weight's own font file (google_fonts has one per weight), so a
    // passed [fontWeight] actually shows.
    final resolvedFamily = FontResolver.resolveVariantFamily(
      labelStyle.fontFamily,
      fontWeight ?? buttonFontWeight,
    );

    Widget buttonContent = Flexible(
      child: CommonText(
        titleText: text,
        overflow: textOverflow,
        maxLines: textOverflow == TextOverflow.visible ? null : 1,
        textAlign: textAlign ?? TextAlign.center,
        textStyle: labelStyle.copyWith(
          fontSize: fontSize ?? 14.sp,
          color: resolvedTextColor,
          fontWeight: fontWeight ?? buttonFontWeight,
          fontFamily: resolvedFamily ?? labelStyle.fontFamily,
        ),
      ),
    );

    if (loading) {
      buttonContent = Semantics(
        label: text,
        excludeSemantics: true,
        child: SizedBox(
          height: 24.0.r,
          width: 24.0.r,
          child: CircularProgressIndicator(
            strokeWidth: 2.0.w,
            color: loaderColor ??
                (type == ButtonType.normal
                    ? colorScheme.onPrimary
                    : bgColor ?? backgroundColor ?? colorScheme.primary),
          ),
        ),
      );
    }

    switch (type) {
      case ButtonType.outline:
        final outlineColor = backgroundColor ?? colorScheme.primary;
        if (icon != null) {
          return OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: buttonSize,
              side: BorderSide(color: outlineColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(borderRadius),
              ),
            ),
            onPressed: pressCallback,
            icon: icon!,
            label: Row(
              mainAxisSize: mainAxisSize,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[buttonContent],
            ),
          );
        }
        return OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: buttonSize,
            side: BorderSide(color: outlineColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
            ),
          ),
          onPressed: pressCallback,
          child: Row(
            mainAxisSize: mainAxisSize,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[buttonContent],
          ),
        );

      case ButtonType.text:
        if (icon != null) {
          return TextButton.icon(
            onPressed: pressCallback,
            icon: icon!,
            label: Row(
              mainAxisSize: mainAxisSize,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[buttonContent],
            ),
          );
        }
        return TextButton(
          onPressed: pressCallback,
          child: Row(
            mainAxisSize: mainAxisSize,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[buttonContent],
          ),
        );

      default:
        if (icon != null) {
          return ElevatedButton.icon(
            onPressed: pressCallback,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  bgColor ?? backgroundColor ?? colorScheme.primary,
              minimumSize: buttonSize,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(borderRadius),
              ),
              disabledBackgroundColor:
                  disabledBackgroundColor ?? loadingBackground,
              // Keeps the button's outline visible while disabled, since its
              // fill can otherwise blend into the surrounding surface color.
              side: disabled && disabledBackgroundColor == null
                  ? BorderSide(color: colorScheme.outline)
                  : null,
            ),
            icon: loading ? const SizedBox.shrink() : icon!,
            label: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[buttonContent],
            ),
          );
        }
        return ElevatedButton(
          onPressed: pressCallback,
          style: ElevatedButton.styleFrom(
            backgroundColor: bgColor ?? backgroundColor ?? colorScheme.primary,
            minimumSize: buttonSize,
            disabledBackgroundColor:
                disabledBackgroundColor ?? loadingBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            // Keeps the button's outline visible while disabled, since its
            // fill can otherwise blend into the surrounding surface color.
            side: disabled && disabledBackgroundColor == null
                ? BorderSide(color: colorScheme.outline)
                : null,
          ),
          child: Row(
            mainAxisSize: mainAxisSize,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[buttonContent],
          ),
        );
    }
  }
}
