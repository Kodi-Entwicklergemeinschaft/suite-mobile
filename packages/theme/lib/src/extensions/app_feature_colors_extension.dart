import 'package:flutter/material.dart';

/// Semantic color slots shared by all feature packages and common_components.
///
/// Each template registers its own instance in [buildThemeData] so that feature
/// widgets automatically inherit the correct palette without importing any
/// template-specific package.
class AppFeatureColors extends ThemeExtension<AppFeatureColors> {
  /// Surface color for cards, bottom-sheets, and fact-cards.
  final Color cardBackground;

  /// Background for filter chips and tag containers.
  final Color chipBackground;

  /// Bottom border / divider color used by custom app-bars.
  final Color appBarBorderColor;

  /// Secondary / description text (muted, below headline).
  final Color descriptionText;

  /// Sub-heading grey — labels, small captions.
  final Color subHeadingText;

  /// Disabled or placeholder text (e.g. empty location field).
  final Color disabledText;

  /// Background for active/selected filter chips (e.g. brand accent pill).
  final Color activeChipBackground;

  /// Foreground (text + icons) on [activeChipBackground].
  final Color activeChipForeground;

  // Optional per-template overrides for external feature packages. Null keeps
  // each feature's own default (usually `colorScheme.primary`), so templates
  // that don't set them look exactly as before. A template sets them when its
  // brand color doesn't read on its own page — e.g. template_a dark mode,
  // where `primary` and the page background are both navy.

  /// Feature screen header (app bar) background.
  final Color? headerBackground;

  /// Title, icons and actions on [headerBackground].
  final Color? headerForeground;

  /// Filled (main) button fill, and filled "add" circles/badges.
  final Color? buttonBackground;

  /// Label, icon and spinner on [buttonBackground].
  final Color? buttonForeground;

  /// Outline button border + label, and dashed/outlined tap targets.
  final Color? outlineButton;

  /// Text buttons, links, "show more" and highlighted tappable values.
  final Color? link;

  /// Progress indicators/spinners drawn on the page.
  final Color? loader;

  /// Icons drawn on the page or on a sheet.
  final Color? icon;

  /// Selected state: checkbox/switch/radio fill, active dots, picked tiles.
  final Color? selected;

  /// Tick/thumb/text drawn on [selected].
  final Color? onSelected;

  /// Border of form inputs (text fields, dropdowns, poll options).
  final Color? inputBorder;

  /// Border of a focused form input.
  final Color? inputFocusBorder;

  /// Menus, popups, dialogs, search pills and other panels.
  final Color? panelBackground;

  /// Text and icons on [panelBackground].
  final Color? panelForeground;

  /// Dividers, separators and drag handles.
  final Color? divider;

  /// Background of feature cards, sheets, dropdowns, calendars and other
  /// surfaces. A template whose own `colorScheme.surface` is not a usable
  /// panel color (template_a inverts it against the page) sets this to a
  /// normal, slightly offset tone of its page; null falls back to
  /// `colorScheme.surface`.
  final Color? surface;

  /// Text and icons on [surface]; null falls back to `colorScheme.onSurface`.
  final Color? onSurface;

  /// Subtle tinted container on a [surface] (calendar day cells, arrows,
  /// idle inputs); null falls back to `colorScheme.surfaceContainerHighest`.
  final Color? surfaceVariant;

  /// Brand-colored decoration drawn directly on the page (dotted borders,
  /// icons, highlighted text, dots). Null keeps the feature's own default,
  /// usually `colorScheme.primary`.
  final Color? accent;

  /// Fill for feature screens built on `CommonAppBar`, whose title and back
  /// icon are drawn in white. Used where [headerBackground] is null and the
  /// template's own app bar is not a dark fill (template_a in light mode);
  /// null falls back to the theme's `appBarTheme`.
  final Color? appBarBackground;

  /// Fill of floating bars drawn over content, such as the poi filter bar.
  /// Null falls back to the theme's `appBarTheme` background.
  final Color? barBackground;

  /// Disabled button fill; null falls back to the feature's own default.
  final Color? disabledFill;

  /// Label on [disabledFill]; null falls back to the feature's own default.
  final Color? disabledForeground;

  /// Accent for search/input outlines, cursors and inline actions (e.g. the
  /// waste calendar address search). Optional: templates that don't set it
  /// keep `colorScheme.primary` — read it via [accentOf].
  final Color? navAccent;

  const AppFeatureColors({
    required this.cardBackground,
    required this.chipBackground,
    required this.appBarBorderColor,
    required this.descriptionText,
    required this.subHeadingText,
    required this.disabledText,
    required this.activeChipBackground,
    required this.activeChipForeground,
    this.headerBackground,
    this.headerForeground,
    this.buttonBackground,
    this.buttonForeground,
    this.outlineButton,
    this.link,
    this.loader,
    this.icon,
    this.selected,
    this.onSelected,
    this.inputBorder,
    this.inputFocusBorder,
    this.panelBackground,
    this.panelForeground,
    this.divider,
    this.surface,
    this.onSurface,
    this.surfaceVariant,
    this.accent,
    this.appBarBackground,
    this.barBackground,
    this.disabledFill,
    this.disabledForeground,
    this.navAccent,
  });

  static const _lightCardBg = Color(0xFFFFFFFF);
  static const _darkCardBg = Color(0xFF171E26);
  static const _lightChipBg = Color(0xFFF8F8F9);
  static const _darkChipBg = Color(0xFF1B262D);
  static const _lightBorder = Color(0xFFEBEBEB);
  static const _darkBorder = Color(0xFF232C39);
  static const _lightDescription = Color(0xFF343434);
  static const _darkDescription = Color(0xFFBABCC5);
  static const _subHeadingGrey = Color(0xFF808080);
  static const _disabledGrey = Color(0xFFB0B0B0);
  static const _activeChipBg = Color(0xFFFFD0E8);
  static const _activeChipFg = Color(0xFF151B23);

  static const light = AppFeatureColors(
    cardBackground: _lightCardBg,
    chipBackground: _lightChipBg,
    appBarBorderColor: _lightBorder,
    descriptionText: _lightDescription,
    subHeadingText: _subHeadingGrey,
    disabledText: _disabledGrey,
    activeChipBackground: _activeChipBg,
    activeChipForeground: _activeChipFg,
  );

  static const dark = AppFeatureColors(
    cardBackground: _darkCardBg,
    chipBackground: _darkChipBg,
    appBarBorderColor: _darkBorder,
    descriptionText: _darkDescription,
    subHeadingText: _subHeadingGrey,
    disabledText: _disabledGrey,
    activeChipBackground: _activeChipBg,
    activeChipForeground: _activeChipFg,
  );

  @override
  AppFeatureColors copyWith({
    Color? cardBackground,
    Color? chipBackground,
    Color? appBarBorderColor,
    Color? descriptionText,
    Color? subHeadingText,
    Color? disabledText,
    Color? activeChipBackground,
    Color? activeChipForeground,
    Color? headerBackground,
    Color? headerForeground,
    Color? buttonBackground,
    Color? buttonForeground,
    Color? outlineButton,
    Color? link,
    Color? loader,
    Color? icon,
    Color? selected,
    Color? onSelected,
    Color? inputBorder,
    Color? inputFocusBorder,
    Color? panelBackground,
    Color? panelForeground,
    Color? divider,
    Color? surface,
    Color? onSurface,
    Color? surfaceVariant,
    Color? accent,
    Color? appBarBackground,
    Color? barBackground,
    Color? disabledFill,
    Color? disabledForeground,
    Color? navAccent,
  }) {
    return AppFeatureColors(
      cardBackground: cardBackground ?? this.cardBackground,
      chipBackground: chipBackground ?? this.chipBackground,
      appBarBorderColor: appBarBorderColor ?? this.appBarBorderColor,
      descriptionText: descriptionText ?? this.descriptionText,
      subHeadingText: subHeadingText ?? this.subHeadingText,
      disabledText: disabledText ?? this.disabledText,
      activeChipBackground: activeChipBackground ?? this.activeChipBackground,
      activeChipForeground: activeChipForeground ?? this.activeChipForeground,
      headerBackground: headerBackground ?? this.headerBackground,
      headerForeground: headerForeground ?? this.headerForeground,
      buttonBackground: buttonBackground ?? this.buttonBackground,
      buttonForeground: buttonForeground ?? this.buttonForeground,
      outlineButton: outlineButton ?? this.outlineButton,
      link: link ?? this.link,
      loader: loader ?? this.loader,
      icon: icon ?? this.icon,
      selected: selected ?? this.selected,
      onSelected: onSelected ?? this.onSelected,
      inputBorder: inputBorder ?? this.inputBorder,
      inputFocusBorder: inputFocusBorder ?? this.inputFocusBorder,
      panelBackground: panelBackground ?? this.panelBackground,
      panelForeground: panelForeground ?? this.panelForeground,
      divider: divider ?? this.divider,
      surface: surface ?? this.surface,
      onSurface: onSurface ?? this.onSurface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      accent: accent ?? this.accent,
      appBarBackground: appBarBackground ?? this.appBarBackground,
      barBackground: barBackground ?? this.barBackground,
      disabledFill: disabledFill ?? this.disabledFill,
      disabledForeground: disabledForeground ?? this.disabledForeground,
      navAccent: navAccent ?? this.navAccent,
    );
  }

  @override
  AppFeatureColors lerp(AppFeatureColors? other, double t) {
    if (other is! AppFeatureColors) return this;
    return AppFeatureColors(
      cardBackground:
          Color.lerp(cardBackground, other.cardBackground, t) ?? cardBackground,
      chipBackground:
          Color.lerp(chipBackground, other.chipBackground, t) ?? chipBackground,
      appBarBorderColor:
          Color.lerp(appBarBorderColor, other.appBarBorderColor, t) ??
              appBarBorderColor,
      descriptionText: Color.lerp(descriptionText, other.descriptionText, t) ??
          descriptionText,
      subHeadingText:
          Color.lerp(subHeadingText, other.subHeadingText, t) ?? subHeadingText,
      disabledText:
          Color.lerp(disabledText, other.disabledText, t) ?? disabledText,
      activeChipBackground:
          Color.lerp(activeChipBackground, other.activeChipBackground, t) ??
              activeChipBackground,
      activeChipForeground:
          Color.lerp(activeChipForeground, other.activeChipForeground, t) ??
              activeChipForeground,
      headerBackground: _lerpOptional(
        headerBackground,
        other.headerBackground,
        t,
      ),
      headerForeground: _lerpOptional(
        headerForeground,
        other.headerForeground,
        t,
      ),
      buttonBackground: _lerpOptional(
        buttonBackground,
        other.buttonBackground,
        t,
      ),
      buttonForeground: _lerpOptional(
        buttonForeground,
        other.buttonForeground,
        t,
      ),
      outlineButton: _lerpOptional(outlineButton, other.outlineButton, t),
      link: _lerpOptional(link, other.link, t),
      loader: _lerpOptional(loader, other.loader, t),
      icon: _lerpOptional(icon, other.icon, t),
      selected: _lerpOptional(selected, other.selected, t),
      onSelected: _lerpOptional(onSelected, other.onSelected, t),
      inputBorder: _lerpOptional(inputBorder, other.inputBorder, t),
      inputFocusBorder: _lerpOptional(
        inputFocusBorder,
        other.inputFocusBorder,
        t,
      ),
      panelBackground: _lerpOptional(panelBackground, other.panelBackground, t),
      panelForeground: _lerpOptional(panelForeground, other.panelForeground, t),
      divider: _lerpOptional(divider, other.divider, t),
      surface: _lerpOptional(surface, other.surface, t),
      onSurface: _lerpOptional(onSurface, other.onSurface, t),
      surfaceVariant: _lerpOptional(surfaceVariant, other.surfaceVariant, t),
      accent: _lerpOptional(accent, other.accent, t),
      appBarBackground: _lerpOptional(
        appBarBackground,
        other.appBarBackground,
        t,
      ),
      barBackground: _lerpOptional(barBackground, other.barBackground, t),
      disabledFill: _lerpOptional(disabledFill, other.disabledFill, t),
      disabledForeground: _lerpOptional(
        disabledForeground,
        other.disabledForeground,
        t,
      ),
      navAccent: _lerpOptional(navAccent, other.navAccent, t),
    );
  }

  /// A null side means "use the feature's default", which can't be blended,
  /// so the overrides switch over at the midpoint of a theme animation.
  static Color? _lerpOptional(Color? a, Color? b, double t) =>
      a == null || b == null ? (t < 0.5 ? a : b) : Color.lerp(a, b, t);

  /// True while [activeChipBackground] is still the built-in pink fallback,
  /// i.e. the template did not override it with its own color.
  bool get usesDefaultActiveChip => activeChipBackground == _activeChipBg;

  /// Last-resort grey, used only when `primary` is itself near-white.
  static const _whiteChipFallbackBg = Color(0xFFA9ADB5);

  Color _rawActiveChipBackground(ColorScheme scheme) =>
      usesDefaultActiveChip ? scheme.secondary : activeChipBackground;

  bool _isNearWhite(Color c) => c.computeLuminance() > 0.9;

  /// Tint of `primary` (primary blended over white) — strong enough to stand
  /// out from a white page and the unselected chip.
  Color _primaryTint(ColorScheme scheme) => _isNearWhite(scheme.primary)
      ? _whiteChipFallbackBg
      : Color.alphaBlend(scheme.primary.withValues(alpha: 0.6), Colors.white);

  /// Fill for selected chips: the theme's `secondary` when the template left
  /// the pink fallback in place, otherwise the template's own color. A white
  /// (or near-white) result is replaced by a light shade of `primary` so it
  /// stays visible.
  Color resolveActiveChipBackground(ColorScheme scheme) {
    final bg = _rawActiveChipBackground(scheme);
    return _isNearWhite(bg) ? _primaryTint(scheme) : bg;
  }

  /// Text/icon color on [resolveActiveChipBackground].
  Color resolveActiveChipForeground(ColorScheme scheme) {
    if (_isNearWhite(_rawActiveChipBackground(scheme))) {
      return _primaryTint(scheme).computeLuminance() > 0.4
          ? _activeChipFg
          : Colors.white;
    }
    return usesDefaultActiveChip ? scheme.onSecondary : activeChipForeground;
  }

  static AppFeatureColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppFeatureColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  /// The template's [navAccent], falling back to `colorScheme.primary` for
  /// templates that don't define one.
  static Color accentOf(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppFeatureColors>()?.navAccent ??
        theme.colorScheme.primary;
  }
}

/// `context.featureColors` — shorthand for [AppFeatureColors.of].
///
/// The `feature*` getters resolve a slot with its fallback to the normal
/// theme color, so a template that leaves a slot null looks exactly as it
/// would without the extension.
extension AppFeatureColorsContext on BuildContext {
  AppFeatureColors get featureColors => AppFeatureColors.of(this);

  /// Card / sheet / dropdown background for feature widgets.
  Color get featureSurface =>
      featureColors.surface ?? Theme.of(this).colorScheme.surface;

  /// Text and icons on [featureSurface].
  Color get onFeatureSurface =>
      featureColors.onSurface ?? Theme.of(this).colorScheme.onSurface;

  /// Tinted container on [featureSurface].
  Color get featureSurfaceVariant =>
      featureColors.surfaceVariant ??
      Theme.of(this).colorScheme.surfaceContainerHighest;

  /// Brand-colored decoration drawn on the page.
  Color get featureAccent =>
      featureColors.accent ?? Theme.of(this).colorScheme.primary;

  /// Filled (main) button / control fill and the content drawn on it.
  Color get featureFill =>
      featureColors.buttonBackground ?? Theme.of(this).colorScheme.primary;
  Color get onFeatureFill =>
      featureColors.buttonForeground ?? Theme.of(this).colorScheme.onPrimary;
}
