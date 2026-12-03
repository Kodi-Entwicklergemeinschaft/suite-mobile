import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/localizations.dart';
import 'package:theme/theme.dart';
import 'common_text.dart';

/// Standardised header for modal bottom sheets.
///
/// Shows a centred [title], an X close button on the right, and an optional
/// back-chevron on the left (enabled via [showBackButton]).
///
/// [onClose] is called when the X button is tapped.
/// [onBack]  is called when the back button is tapped (required when
///           [showBackButton] is true).
/// [trailing] is an optional small widget (e.g. an info icon) rendered
///            directly after the title text.
class CommonBottomSheetHeader extends StatelessWidget {
  final String title;
  final bool showBackButton;
  final VoidCallback onClose;
  final VoidCallback? onBack;
  final Widget? trailing;

  const CommonBottomSheetHeader({
    super.key,
    required this.title,
    required this.onClose,
    this.showBackButton = false,
    this.onBack,
    this.trailing,
  }) : assert(
          !showBackButton || onBack != null,
          'onBack must be provided when showBackButton is true',
        );

  @override
  Widget build(BuildContext context) {
    final textColor = AppTextColors.of(context).normal;
    final surfaceColor = context.featureSurface;
    final borderColor = Theme.of(context).dividerTheme.color ??
        Theme.of(context).colorScheme.outlineVariant;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 20.h),
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(bottom: BorderSide(color: borderColor)),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(36),
          topRight: Radius.circular(36),
        ),
      ),
      child: Row(
        children: [
          // ── Left: back button or sizebox ──────────────────────────────
          if (showBackButton)
            Semantics(
              button: true,
              label: 'back_button_label'.tr,
              child: GestureDetector(
                onTap: onBack,
                child: SizedBox(
                  width: 42.w,
                  height: 42.h,
                  child: ExcludeSemantics(
                    child: Icon(
                      Icons.chevron_left,
                      size: 28.sp,
                      color: textColor,
                    ),
                  ),
                ),
              ),
            )
          else
            SizedBox(width: 42.w, height: 42.h),

          // ── Centre: title (+ optional trailing widget) ──────────────────
          Expanded(
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Semantics(
                      header: true,
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.34,
                        child: CommonText(
                          titleText: title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textStyle: TextStyle(
                            fontSize: 20.sp,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (trailing != null) ...[SizedBox(width: 8.w), trailing!],
                ],
              ),
            ),
          ),

          // ── Right: close (X) button ───────────────────────────────────
          Semantics(
            button: true,
            label: 'close_label'.tr,
            child: GestureDetector(
              onTap: onClose,
              child: Container(
                width: 42.w,
                height: 42.h,
                decoration: BoxDecoration(
                  color: surfaceColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: borderColor, width: 0.875),
                ),
                child: ExcludeSemantics(
                  child: Icon(Icons.close, size: 14.sp, color: textColor),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
