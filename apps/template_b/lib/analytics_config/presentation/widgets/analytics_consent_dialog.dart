import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/locale.dart';
import 'package:common_components/common_components.dart';

/// One-time, non-dismissible GDPR consent prompt for analytics tracking.
///
/// Shown once ever on first launch (see `analyticsConsentProvider` in
/// analytics_consent_provider.dart). [onAllow]/[onDeny] must persist the
/// decision before this dialog is dismissed. The choice can be changed
/// later from the Settings screen's analytics toggle — this dialog itself
/// is never shown again once answered.
class AnalyticsConsentDialog extends StatelessWidget {
  const AnalyticsConsentDialog({
    super.key,
    required this.onAllow,
    required this.onDeny,
  });

  final VoidCallback onAllow;
  final VoidCallback onDeny;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onAllow,
    required VoidCallback onDeny,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          AnalyticsConsentDialog(onAllow: onAllow, onDeny: onDeny),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      canPop: false,
      child: AlertDialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 32.w),
        titlePadding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 8.h),
        contentPadding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 12.h),
        actionsPadding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 16.h),
        title: CommonText(
          titleText: 'analytics_consent_title'.tr,
          isHeader: true,
          textAlign: TextAlign.center,
          textStyle: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        content: CommonText(
          titleText: 'analytics_consent_message'.tr,
          textAlign: TextAlign.center,
          maxLines: 6,
          overflow: TextOverflow.visible,
          textStyle: theme.textTheme.bodySmall,
        ),
        actions: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  'analytics_consent_allow'.tr,
                  size: ButtonSize.small,
                  onPressed: onAllow,
                  mainAxisSize: MainAxisSize.max,
                ),
              ),
              SizedBox(height: 6.h),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  'analytics_consent_deny'.tr,
                  type: ButtonType.outline,
                  size: ButtonSize.small,
                  onPressed: onDeny,
                  mainAxisSize: MainAxisSize.max,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
