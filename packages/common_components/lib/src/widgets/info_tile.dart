import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'common_text.dart';

class InfoTile extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? iconBackgroundColor;
  final Color? iconColor;
  final Color? textColor;
  final IconData icon;

  const InfoTile({
    super.key,
    required this.text,
    this.onTap,
    this.backgroundColor,
    this.iconBackgroundColor,
    this.iconColor,
    this.textColor,
    this.icon = Icons.info,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final bgColor = backgroundColor ?? colors.surface;
    final iconBgColor = iconBackgroundColor ?? colors.primary;
    final iColor = iconColor ?? colors.onPrimary;
    final tColor = textColor ?? colors.onSurface;

    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: colors.primary.withValues(alpha: 0.1)),
        ),
        padding: EdgeInsets.all(12.w),
        child: Row(
          children: [
            // Icon
            Container(
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              padding: EdgeInsets.all(12.w),
              child: Icon(icon, color: iColor, size: 24.0.r),
            ),
            SizedBox(width: 16.w),
            // Text
            Expanded(
              child: CommonText(
                titleText: text,
                textStyle: TextStyle(
                  color: tColor,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
