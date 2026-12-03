import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:locale/locale.dart';
import 'package:template_c/core/widgets/template_c_loader.dart';

/// Circular "use current location" button with the crosshair icon.
///
/// Shared by the intro-journey location screen (42/21, on the map) and the
/// regular location selection screen (32/16, in the header); each passes
/// its own size and colors.
class CurrentLocationButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onTap;
  final Color backgroundColor;
  final Color iconColor;
  final double size;
  final double iconSize;
  final bool showShadow;

  const CurrentLocationButton({
    super.key,
    required this.isLoading,
    required this.onTap,
    required this.backgroundColor,
    required this.iconColor,
    this.size = 42,
    this.iconSize = 21,
    this.showShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'use_current_location'.tr,
      child: GestureDetector(
        onTap: isLoading ? null : onTap,
        child: Container(
          width: size.r,
          height: size.r,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: backgroundColor,
            shape: BoxShape.circle,
            boxShadow: showShadow
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: isLoading
              ? TemplateCLoader(compact: true, size: iconSize)
              : SvgPicture.asset(
                  'assets/icons/current_location_icon.svg',
                  width: iconSize.r,
                  height: iconSize.r,
                  colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                ),
        ),
      ),
    );
  }
}
