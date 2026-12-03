import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:template_c/core/utils/template_c_colors.dart';
import 'package:theme/theme.dart';

ThemeData buildThemeData(
  AppColors colors,
  Brightness brightness,
  AppFont font,
) {
  final isDark = brightness == Brightness.dark;
  final baseTheme = isDark
      ? ThemeData.dark().textTheme
      : ThemeData.light().textTheme;
  const fontDark = TemplateCColors.textDark;
  const fontLight = TemplateCColors.textAndIconWhite;
  // Modals, sheets and dialogs all paint on the card surface so every
  // overlay shares one background per mode.
  final modalSurface = isDark
      ? TemplateCColors.darkModeCardBg
      : TemplateCColors.lightModeCardBg;
  // Page background from the theme API (white / near-black when the tenant
  // sets none). Only the page and app bar follow it; cards, chips and the
  // like keep this template's own fixed colors.
  final background = colors.getBackground(isDark);
  final modalBarrier = Colors.black.withValues(alpha: 0.6);

  return ThemeData(
    brightness: brightness,
    primaryColor: colors.primary,
    scaffoldBackgroundColor: background,
    colorScheme: isDark
        ? ColorScheme.dark(
            primary: colors.primary,
            // Contrast-picked text/icon colour on primary fills (e.g. the
            // calendar's confirm button); ColorScheme.dark defaults to black.
            onPrimary: colors.onPrimary,
            secondary: colors.secondary,
            error: colors.error,
            surface: modalSurface,
            onSurfaceVariant: TemplateCColors.darkModeTertiaryText,
            // Nested fills inside modals (calendar arrows, month pill/grid).
            surfaceContainerHighest: TemplateCColors.darkModeChipBg,
          )
        : ColorScheme.light(
            primary: colors.primary,
            onPrimary: colors.onPrimary,
            secondary: colors.secondary,
            error: colors.error,
            surface: modalSurface,
            onSurfaceVariant: TemplateCColors.lightModeTertiaryText,
            // Nested fills inside modals (calendar arrows, month pill/grid).
            surfaceContainerHighest: TemplateCColors.lightModeChipBg,
          ),
    useMaterial3: true,
    extensions: [
      AppTextColors(
        normal: isDark ? fontLight : fontDark,
        inverse: isDark ? fontDark : fontLight,
      ),
      AppContainerColors(
        normal: colors.getBackground(!isDark),
        inverse: isDark ? colors.lightBackground : colors.darkBackground,
      ),
      AppErrorColors(
        success: colors.primary,
        warning: colors.warning,
        error: colors.error,
      ),
      (isDark ? AppFeatureColors.dark : AppFeatureColors.light).copyWith(
        // Blue 2 (accent) in dark mode only; feature packages read it via
        // AppFeatureColors.accentOf so other templates keep primary.
        navAccent: isDark ? colors.accent : colors.primary,
        activeChipBackground: colors.secondary,
        // Picked from the fill's luminance, not the theme mode: a pale
        // tenant secondary needs dark text in dark mode too.
        activeChipForeground:
            ThemeData.estimateBrightnessForColor(colors.secondary) ==
                Brightness.light
            ? fontDark
            : fontLight,
      ),
      (isDark ? TemplateCThemeColors.dark : TemplateCThemeColors.light)
          .copyWith(
            // Blue 2 (accent) is dark-mode only, for contrast on dark
            // backgrounds; light mode keeps the primary brand colour.
            navAccent: isDark ? colors.accent : colors.primary,
            secondaryTextTheme: font.secondaryFontFamily != null
                ? _getTextTheme(font.secondaryFontFamily!, baseTheme).apply(
                    bodyColor: isDark ? fontLight : fontDark,
                    displayColor: isDark ? fontLight : fontDark,
                  )
                : null,
            splashGradient: LinearGradient(
              begin: Alignment(0.9, -1.0),
              end: Alignment(-0.9, 1.0),
              colors: [
                _generateGradientColor(colors.primary),
                colors.primary,
                colors.primary,
              ],
              stops: const [0.00, 0.5805, 1.0],
            ),
          ),
    ],

    // App Bar Theme
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      elevation: 0,
      surfaceTintColor: colors.primary.withValues(alpha: 0),
    ),

    // Icon Button Theme
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return colors.primary.withValues(alpha: 0.5);
          }
          return colors.primary;
        }),
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return colors.primary.withValues(alpha: 0.1);
          }
          return null;
        }),
      ),
    ),

    // Outlined Button Theme
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        minimumSize: WidgetStateProperty.all(const Size(0, 48)),
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
        ),
        side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return BorderSide(color: colors.secondary.withValues(alpha: 0.5));
          }
          return BorderSide(color: colors.primary);
        }),
        foregroundColor: WidgetStateProperty.all(colors.primary),
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return colors.primary.withValues(alpha: 0.1);
          }
          return null;
        }),
      ),
    ),

    // Elevated Button Theme
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(
        minimumSize: WidgetStateProperty.all(const Size(0, 48)),
        padding: WidgetStateProperty.all(
          const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return colors.secondary.withValues(alpha: 0.3);
          }
          if (states.contains(WidgetState.pressed)) {
            return colors.primary.withValues(alpha: 0.8);
          }
          return colors.primary;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return colors.primary.withValues(alpha: 0.5);
          }
          return isDark ? fontLight : fontDark;
        }),
        elevation: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return 0.0;
          if (states.contains(WidgetState.pressed)) return 2.0;
          return 1.0;
        }),
        overlayColor: WidgetStateProperty.all(
          colors.primary.withValues(alpha: 0),
        ),
      ),
    ),

    // Chip Theme
    // chipTheme: ChipThemeData(
    //   backgroundColor: backgroundColor.withValues(alpha: 0),
    //   disabledColor: colors.secondary.withValues(alpha: 0.3),
    //   selectedColor: colors.primary,
    //   secondarySelectedColor: colors.primary,
    //   padding: const EdgeInsets.symmetric(horizontal: 8),
    //   labelStyle: TextStyle(color: textColor),
    //   secondaryLabelStyle: TextStyle(color: backgroundColor),
    //   side: BorderSide(color: colors.secondary),
    //   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    // ),

    // Switch Theme
    // switchTheme: SwitchThemeData(
    //   thumbColor: WidgetStateProperty.resolveWith((states) {
    //     if (states.contains(WidgetState.selected)) {
    //       return colors.secondary.withValues(alpha: 0.6);
    //     }
    //     return colors.secondary.withValues(alpha: 0.6);
    //   }),
    //   trackColor: WidgetStateProperty.resolveWith((states) {
    //     if (states.contains(WidgetState.selected)) {
    //       return Color.fromRGBO(2, 128, 255, 1);
    //     }
    //     return isDark?Color.fromRGBO(48, 61, 80, 1):Color.fromRGBO(235, 235, 235, 1);
    //   }),
    // ),

    // Radio Theme
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return colors.primary;
        }
        return null;
      }),
    ),

    // Dialog Theme
    dialogTheme: DialogThemeData(
      backgroundColor: modalSurface,
      surfaceTintColor: Colors.transparent,
      barrierColor: modalBarrier,
    ),

    // Bottom Sheet Theme
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: modalSurface,
      modalBackgroundColor: modalSurface,
      modalBarrierColor: modalBarrier,
      // Sheets draw their own rounded container; any elevation tint/shadow
      // would show as a 16px-radius halo outside the 36px corners.
      elevation: 0,
      modalElevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
    ),

    // Tab Bar Theme
    // tabBarTheme: TabBarThemeData(
    //   indicatorColor: colors.primary,
    //   labelColor: colors.primary,
    //   unselectedLabelColor: textSecondaryColor,
    //   labelStyle: const TextStyle(fontWeight: FontWeight.w600),
    // ),

    // Divider Theme
    dividerTheme: DividerThemeData(
      color: isDark ? Color(0xff232C39) : Color(0xffEBEBEB),
      thickness: 1,
      space: 1,
    ),

    dividerColor: isDark ? Color(0xff232C39) : Color(0xffEBEBEB),

    // Text Theme
    textTheme: _getTextTheme(font.fontFamily, baseTheme).apply(
      bodyColor: isDark ? fontLight : fontDark,
      displayColor: isDark ? fontLight : fontDark,
    ),
  );
}

/// Get text theme from Google Fonts with fallback to system fonts
TextTheme _getTextTheme(String fontFamily, TextTheme baseTheme) {
  try {
    // Try to get the font from Google Fonts
    return GoogleFonts.getTextTheme(fontFamily, baseTheme);
  } catch (e) {
    // Fallback to Roboto if font loading fails (offline, network issue, etc)
    return GoogleFonts.robotoTextTheme(baseTheme);
  }
}

Color _generateGradientColor(Color baseColor) {
  final hsl = HSLColor.fromColor(baseColor);

  // 🎯 Tunable parameters (you can tweak later if needed)
  const double hueShift = -15; // slight shift toward vibrant tone
  const double lightnessBoost = 0.14; // make it brighter
  const double saturationBoost = 0.05; // enhance vibrancy

  final double newHue = (hsl.hue + hueShift) % 360;
  final double newLightness = (hsl.lightness + lightnessBoost).clamp(0.0, 1.0);
  final double newSaturation = (hsl.saturation + saturationBoost).clamp(
    0.0,
    1.0,
  );

  return hsl
      .withHue(newHue)
      .withLightness(newLightness)
      .withSaturation(newSaturation)
      .toColor();
}
