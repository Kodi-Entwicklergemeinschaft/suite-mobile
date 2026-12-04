import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/analytics_config/presentation/analytics_config_provider.dart';
import 'package:template_b/analytics_config/presentation/analytics_consent_provider.dart';
import 'package:template_b/analytics_config/presentation/widgets/analytics_consent_dialog.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:theme/theme.dart' show appThemeProvider;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:template_b/core/utils/session_expire_dialog.dart';
import '../controllers/splash_controller.dart';

/// Splash screen shown during app bootstrap
///
/// This screen is displayed while the app initializes critical data.
/// Watches splash controller and navigates to home when initialization succeeds.
class SplashScreen extends BaseStatefulWidget {
  const SplashScreen({super.key});

  @override
  String get screenName => AppRouteConstants.splash.name;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends BaseStatefulWidgetState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Initialize app after frame is rendered

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(splashControllerProvider.notifier).initializeApp();
    });
  }

  Future<void> _maybeShowAnalyticsConsentDialog() async {
    if (ref.read(analyticsConsentProvider) != null) return;
    final config = await ref.read(analyticsConfigProvider.future);
    if (!config.isEnabled) return;
    if (!mounted) return;
    await AnalyticsConsentDialog.show(
      context,
      onAllow: () async {
        // Awaited before popping — setConsent persists to prefs and only
        // updates analyticsConsentProvider's state after that. Popping
        // first (as this used to) let navigation/remounts elsewhere (e.g.
        // BottomNavigation's own consent check) run their
        // `analyticsConsentProvider != null` guard before this had actually
        // updated, so they'd see "unanswered" and show the dialog a second
        // time right after this one closed.
        await ref.read(analyticsConsentProvider.notifier).setConsent(true);
        if (context.mounted) Navigator.of(context).pop();
      },
      onDeny: () async {
        await ref.read(analyticsConsentProvider.notifier).setConsent(false);
        if (context.mounted) Navigator.of(context).pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appTheme = ref.watch(appThemeProvider);
    final splashState = ref.watch(splashControllerProvider);

    // Navigate to home when initialization succeeds
    ref.listen(splashControllerProvider, (previous, next) {
      debugPrint(
        'Splash: Listen triggered - isLoading: ${next.isLoading}, isSuccess: ${next.isSuccess}, hasError: ${next.hasError}',
      );

      if (next.isSuccess && !next.isLoading) {
        debugPrint('Splash: Success state detected');
        Future.delayed(const Duration(seconds: 2), () async {
          if (!context.mounted) return;
          if (SessionExpireDialog.isShowing) return;
          await _maybeShowAnalyticsConsentDialog();
          if (!context.mounted) return;
          context.goNamed(next.destination);
        });
      }
    });

    // No AppBar on this screen, so the status bar icon color isn't
    // auto-derived — set it explicitly from the current theme brightness.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: isDark
            ? appTheme.colors.darkBackground
            : appTheme.colors.lightBackground,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (splashState.isLoading)
                Center(child: CommonCircularProgessIndicator())
              else if (appTheme.assets?.splashUrl != null &&
                  appTheme.assets!.splashUrl!.isNotEmpty)
                SizedBox(
                  width: 160.r,
                  height: 160.r,
                  child: CommonImage(
                    imagePath: appTheme.assets!.splashUrl!,
                    fit: BoxFit.contain,
                  ),
                )
              else
                SizedBox(width: 160.r, height: 160.r),

              // Title
              SizedBox(height: 24.h),
              Visibility(
                visible: false,
                child: CommonText(
                  titleText: 'Demo',
                  textStyle: TextStyle(
                    fontSize: 24.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
