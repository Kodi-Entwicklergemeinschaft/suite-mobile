import 'package:common_components/common_components.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:locale/locale.dart';
import 'package:onboarding/controller/onboarding_controller.dart';
import 'package:onboarding/data/models/onboarding_choice_option_model.dart';
import 'package:onboarding/data/models/onboarding_screen_model.dart';
import 'package:onboarding/presentation/utils/onboarding_dark_assets.dart';
import 'package:onboarding/presentation/utils/onboarding_scale.dart';
import 'package:theme/theme.dart';
import 'onboarding_header.dart';

class OnboardingAccountChoiceBody extends ConsumerWidget {
  final OnboardingScreenModel screen;
  final ValueChanged<String> onOptionSelected;

  final Color? accentColor;

  /// Fill of the selected card's icon box. The tenant secondary when null.
  final Color? selectedIconColor;

  const OnboardingAccountChoiceBody({
    super.key,
    required this.screen,
    required this.onOptionSelected,
    this.accentColor,
    this.selectedIconColor,
  });

  static IconData _iconFor(String key) {
    switch (key) {
      case 'createAccount':
        return Icons.add;
      case 'withoutAccount':
        return Icons.arrow_forward;
      default:
        return Icons.check;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingControllerProvider);
    final theme = Theme.of(context);
    final tenantColors = ref.watch(appThemeProvider).colors;
    final resolvedAccentColor = accentColor ?? theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;

    // No filled card in either mode — the screen's own background shows
    // through and the card is just outlined, like the other onboarding
    // screens. Text follows the page: white on the dark page, the theme's
    // text color on a light one.
    const cardColor = Colors.transparent;
    final cardForegroundColor = isDark
        ? Colors.white
        : (theme.extension<AppTextColors>()?.normal ??
              theme.colorScheme.onSurface);

    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(height: 30.h),
          OnboardingHeader(
            screen: screen,
            showDescription: false,
            headingFontWeight: FontWeight.w900,
          ),
          SizedBox(height: 26.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w),

            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final option in screen.options) ...[
                    Expanded(
                      child: _AccountChoiceCard(
                        option: option,
                        selected: option.key == state.selectedAccountChoiceKey,
                        accentColor: resolvedAccentColor,
                        selectedIconBackground:
                            selectedIconColor ?? tenantColors.secondary,
                        cardColor: cardColor,
                        isDark: isDark,
                        infoText: screen.hint,
                        foregroundColor: cardForegroundColor,
                        fallbackIcon: _iconFor(option.key),
                        onTap: () => onOptionSelected(option.key),
                      ),
                    ),
                    if (option != screen.options.last) SizedBox(width: 10.w),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountChoiceCard extends StatelessWidget {
  final OnboardingChoiceOptionModel option;
  final bool selected;
  final Color accentColor;
  final Color selectedIconBackground;
  final Color cardColor;
  final Color foregroundColor;
  final bool isDark;

  /// Shown in a tap-to-open tooltip under the info icon on the
  /// `withoutAccount` card. No icon when null/empty.
  final String? infoText;

  final IconData fallbackIcon;
  final VoidCallback onTap;

  const _AccountChoiceCard({
    required this.option,
    required this.selected,
    required this.accentColor,
    required this.selectedIconBackground,
    required this.cardColor,
    required this.foregroundColor,
    required this.isDark,
    required this.infoText,
    required this.fallbackIcon,
    required this.onTap,
  });

  static const double _maxIconSize = 160;

  static const double _minCardHeight = 350;
  static const int _descriptionMaxLines = 5;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = option.iconFor(
      dark: OnboardingDarkAssetsScope.isDarkOf(context),
    );
    final hasIcon = icon != null && icon.isNotEmpty;

    return Semantics(
      button: true,
      selected: selected,
      label: [
        option.label,
        if (option.description != null && option.description!.isNotEmpty)
          option.description,
        selected
            ? 'onboarding_account_choice_selected'.tr
            : 'onboarding_account_choice_not_selected'.tr,
      ].join('. '),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: ExcludeSemantics(
          child: Stack(
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: _minCardHeight.h),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 18.h,
                  ),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: selected
                          ? accentColor
                          : isDark
                          ? accentColor.withValues(alpha: 0.6)
                          : theme.colorScheme.outline.withValues(alpha: 0.3),
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (hasIcon)
                        SizedBox(
                          width: _maxIconSize.r,
                          height: _maxIconSize.r,
                          child: CommonImage(
                            imagePath: icon,
                            fit: BoxFit.contain,
                          ),
                        )
                      else
                        Container(
                          width: 60.r,
                          height: 60.r,
                          decoration: BoxDecoration(
                            color: selected
                                ? selectedIconBackground
                                : const Color(0xFFE0E0E0),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Icon(
                            fallbackIcon,
                            color: selected ? Colors.white : Colors.black,
                            size: 28.r,
                          ),
                        ),
                      SizedBox(height: 16.h),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6.w),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (option.label.isNotEmpty)
                              CommonText(
                                titleText: option.label,
                                textAlign: TextAlign.center,
                                textStyle: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18.sp,
                                  color: foregroundColor,
                                ),
                              ),
                            if (option.description != null &&
                                option.description!.isNotEmpty) ...[
                              SizedBox(height: 6.h),
                              CommonText(
                                titleText: option.description!,
                                textAlign: TextAlign.center,
                                maxLines: _descriptionMaxLines,
                                overflow: TextOverflow.ellipsis,
                                textStyle: theme.textTheme.bodySmall?.copyWith(
                                  color: foregroundColor.withValues(alpha: 0.8),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(height: 16.h),
                      Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: selected
                            ? accentColor
                            : foregroundColor.withValues(alpha: 0.5),
                        size: 20.r,
                      ),
                    ],
                  ),
                ),
              ),
              if (option.key == 'withoutAccount' &&
                  infoText != null &&
                  infoText!.isNotEmpty)
                Positioned(
                  top: 4.h,
                  right: 4.w,
                  child: _InfoPopupIcon(
                    text: infoText!,
                    // Same color as the card's text: the card is transparent,
                    // so white would vanish on a light background.
                    iconColor: foregroundColor,
                    isDark: isDark,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Info icon that opens a small popup right under it on tap, with an arrow
/// pointing at the icon so it reads as part of it. Tap anywhere else (or wait
/// [_autoHideAfter]) to close.
class _InfoPopupIcon extends StatefulWidget {
  final String text;
  final Color iconColor;
  final bool isDark;

  const _InfoPopupIcon({
    required this.text,
    required this.iconColor,
    required this.isDark,
  });

  @override
  State<_InfoPopupIcon> createState() => _InfoPopupIconState();
}

class _InfoPopupIconState extends State<_InfoPopupIcon> {
  static const _autoHideAfter = Duration(seconds: 10);

  final _portal = OverlayPortalController();
  final _link = LayerLink();
  Timer? _hideTimer;

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _toggle() {
    _hideTimer?.cancel();
    if (_portal.isShowing) {
      _portal.hide();
      return;
    }
    _portal.show();
    _hideTimer = Timer(_autoHideAfter, () {
      if (mounted && _portal.isShowing) _portal.hide();
    });
  }

  void _hide() {
    _hideTimer?.cancel();
    if (_portal.isShowing) _portal.hide();
  }

  @override
  Widget build(BuildContext context) {
    final iconSize = 24.r;
    final iconPadding = 4.r;
    final bubbleColor = widget.isDark ? Colors.white : Colors.black;
    final textColor = widget.isDark ? Colors.black : Colors.white;
    final arrowWidth = 14.r;
    final arrowHeight = 8.r;
    // Centers the arrow under the icon: the popup's right edge is aligned to
    // the icon's right edge.
    final arrowRight = iconPadding + iconSize / 2 - arrowWidth / 2;

    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _hide,
            ),
          ),
          CompositedTransformFollower(
            link: _link,
            targetAnchor: Alignment.bottomRight,
            followerAnchor: Alignment.topRight,
            child: Material(
              type: MaterialType.transparency,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 230.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(right: arrowRight),
                      child: CustomPaint(
                        size: Size(arrowWidth, arrowHeight),
                        painter: _ArrowPainter(color: bubbleColor),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: bubbleColor,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        widget.text,
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: textColor),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      child: CompositedTransformTarget(
        link: _link,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: Padding(
            padding: EdgeInsets.all(iconPadding),
            child: Icon(
              Icons.info_outline,
              color: widget.iconColor,
              size: iconSize,
            ),
          ),
        ),
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  final Color color;

  const _ArrowPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArrowPainter oldDelegate) => oldDelegate.color != color;
}
