import 'package:flutter/material.dart';

class TemplateCColors {
  //Scaffold background
  static const lightModeBackground = Color(0xFFFFFFFF);
  static const darkModeBackground = Color(0xFF0B0F13);

  //Chip Colors
  static const lightModeChipBg = Color(0xFFF8F8F9);
  static const darkModeChipBg = Color(0xFF1B262D);

  //Card Colors
  static const lightModeCardBg = Color(0xFFFFFFFF);
  static const darkModeCardBg = Color(0xFF171E26);

  //Stroke / border Colors
  static const lightModeStroke = Color(0xFFEBEBEB);
  static const darkModeStroke = Color(0x14FFFFFF);

  //Link button fill (pills inside cards / modals)
  static const lightModeButtonLink = Color(0xFFF1F1F3);
  static const darkModeButtonLink = Color(0xFF273241);

  //Frosted bars: bottom navigation and the "Ticket buchen" bar
  //(Figma fills/nav-bar and its top line). One source, so the bars match.
  static const lightModeNavBarFill = Color.fromRGBO(255, 255, 255, 0.8);
  static const darkModeNavBarFill = Color.fromRGBO(11, 15, 19, 0.7);
  static const lightModeNavBarStroke = Color.fromRGBO(255, 255, 255, 0.8);
  static const darkModeNavBarStroke = Color.fromRGBO(35, 44, 57, 0.7);

  //Box nested inside a box (e.g. image frame inside a card)
  static const lightModeBoxInBox = Color(0xFFFFFFFF);
  static const darkModeBoxInBox = Color(0xFF303D50);

  //Text Colors
  static const textBlue = Color(0xFF0280FF);
  static const textPurple = Color(0xFF7C5AE2);
  static const textPink = Color(0xFFFFD0E8);
  static const textAndIconWhite = Color(0xFFF1F2F3);
  static const textAndIconGray = Color(0xFF6C6E7A);
  static const textGrayV2 = Color(0xFF798CA3);
  static const textDark = Color(0xFF151B23);
  static const subHeadingGrey = Color(0xFF808080);
  static const textDescriptionDark = Color(0xFF343434);
  static const textDescriptionLight = Color(0xFFBABCC5);
  static const lightModeTertiaryText = Color(0xFF737373);
  static const darkModeTertiaryText = Color(0xFF808498);

  //Bg
  static const primaryBlue = Color(0xFF1C4EFF);
  static const primaryPink = Color(0xFFFFD0E8);

  //Button
  static const buttonRed = Color(0xFFFF1C1C);
}

class TemplateCThemeColors extends ThemeExtension<TemplateCThemeColors> {
  final Color bgColor;
  final Color chipBg;
  final Color surfaceBg;
  final Color stroke;
  final Color buttonLink;
  final Color boxInBox;

  /// Active bottom-nav item, search field outline and search cancel action.
  /// Tenant accent colour (Blue 2) in dark mode, primary (Blue 1) in light.
  final Color navAccent;
  final TextTheme? secondaryTextTheme;
  final Gradient? splashGradient;

  const TemplateCThemeColors({
    required this.bgColor,
    required this.chipBg,
    required this.surfaceBg,
    required this.stroke,
    required this.buttonLink,
    required this.boxInBox,
    this.navAccent = TemplateCColors.primaryBlue,
    this.secondaryTextTheme,
    this.splashGradient,
  });

  static const light = TemplateCThemeColors(
    bgColor: TemplateCColors.lightModeBackground,
    chipBg: TemplateCColors.lightModeChipBg,
    surfaceBg: TemplateCColors.lightModeCardBg,
    stroke: TemplateCColors.lightModeStroke,
    buttonLink: TemplateCColors.lightModeButtonLink,
    boxInBox: TemplateCColors.lightModeBoxInBox,
  );

  static const dark = TemplateCThemeColors(
    bgColor: TemplateCColors.darkModeBackground,
    chipBg: TemplateCColors.darkModeChipBg,
    surfaceBg: TemplateCColors.darkModeCardBg,
    stroke: TemplateCColors.darkModeStroke,
    buttonLink: TemplateCColors.darkModeButtonLink,
    boxInBox: TemplateCColors.darkModeBoxInBox,
  );

  @override
  TemplateCThemeColors copyWith({
    Color? bgColor,
    Color? chipBg,
    Color? surfaceBg,
    Color? stroke,
    Color? buttonLink,
    Color? boxInBox,
    Color? navAccent,
    TextTheme? secondaryTextTheme,
    Gradient? splashGradient,
  }) {
    return TemplateCThemeColors(
      bgColor: bgColor ?? this.bgColor,
      chipBg: chipBg ?? this.chipBg,
      surfaceBg: surfaceBg ?? this.surfaceBg,
      stroke: stroke ?? this.stroke,
      buttonLink: buttonLink ?? this.buttonLink,
      boxInBox: boxInBox ?? this.boxInBox,
      navAccent: navAccent ?? this.navAccent,
      secondaryTextTheme: secondaryTextTheme ?? this.secondaryTextTheme,
      splashGradient: splashGradient ?? this.splashGradient,
    );
  }

  @override
  TemplateCThemeColors lerp(TemplateCThemeColors? other, double t) {
    if (other == null) return this;
    return TemplateCThemeColors(
      bgColor: Color.lerp(bgColor, other.bgColor, t)!,
      chipBg: Color.lerp(chipBg, other.chipBg, t)!,
      surfaceBg: Color.lerp(surfaceBg, other.surfaceBg, t)!,
      stroke: Color.lerp(stroke, other.stroke, t)!,
      buttonLink: Color.lerp(buttonLink, other.buttonLink, t)!,
      boxInBox: Color.lerp(boxInBox, other.boxInBox, t)!,
      navAccent: Color.lerp(navAccent, other.navAccent, t)!,
      secondaryTextTheme: t < 0.5
          ? secondaryTextTheme
          : other.secondaryTextTheme,
      splashGradient: t < 0.5 ? splashGradient : other.splashGradient,
    );
  }
}

extension TemplateCThemeColorsX on BuildContext {
  TemplateCThemeColors get templateColors =>
      Theme.of(this).extension<TemplateCThemeColors>()!;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
