import 'dart:async';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:onboarding/onboarding.dart' as onboarding_pkg;
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/feat/auth/domain/onboarding_auth_bridge.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/legal/constant/legal_type.dart';
import 'package:template_b/feat/legal/controller/legal_controller.dart';
import 'package:template_b/feat/legal/model/response/legal_response_model.dart';
import 'package:template_b/feat/profile/domain/usecases/save_notification_prefs_usecase.dart';
import 'package:template_b/feat/settings/controller/settings_controller.dart';
import 'package:template_b/routes/app_routes.dart';

/// Passed as route `extra` from the onboarding `auth` screen to sign-in, so
/// that a successful sign-in resumes the carousel at whatever comes after
/// the screen the user signed in from, instead of jumping straight to
/// bottom nav (unless that auth screen was already the last one). Sign-up
/// doesn't need this — it's pushed (not go'd) and its own success handler
/// just pops back to this same screen/index with no extra bookkeeping.
class OnboardingResumeParams {
  final int nextIndex;
  final int totalScreens;

  const OnboardingResumeParams({
    required this.nextIndex,
    required this.totalScreens,
  });

  bool get isLastScreen => nextIndex >= totalScreens;
}

/// App-side onboarding screen — extends the CMS-driven carousel from the
/// shared `onboarding` package and decides what each button behavior means
/// for template_b specifically, since that package has no knowledge of this
/// app's routes.
///
/// When the tenant's config has an in-carousel `registration`/`login`
/// screen, the package renders it and submits through
/// [handleOnboardingRegistrationSubmit]/[handleOnboardingLoginSubmit].
/// `signin`/`signup` only reach [_handleButtonAction] as a fallback when no
/// such screen exists, and then go to the app's existing auth screens.
/// `view_terms_of_use`/`view_privacy_policy` fetch the same legal action the
/// Settings > Legal screen uses and hand it to [TemplateBHandler].
/// Any other terminal behavior (carousel exhausted, `proceed`) marks
/// onboarding complete and enters bottom nav.
class TemplateBOnboardingScreen extends onboarding_pkg.OnboardingScreen {
  // Deliberately NOT passing `designSize` here, even though this app's own
  // ScreenUtilInit uses Size(375, 812) — the onboarding package's `.w`/`.h`/
  // `.r` literals (button heights, account-choice card dimensions, etc.)
  // were visually tuned against template_a's design (496x1075), not this
  // app's. Passing template_b's own "correct" designSize scales those same
  // literals up (dividing by a smaller reference width increases the
  // ratio), making fields/cards look oversized here even though the numbers
  // are "more correct" on paper. Until this package's widgets get their own
  // template_b-tuned literals (a real design pass), staying on the default
  // (template_a's) reference is what actually matches this app's
  // last-known-good rendering.
  const TemplateBOnboardingScreen({super.key})
    : super(
        onButtonActionCallback: _handleButtonAction,
        accountChoiceIconColor: _accountChoiceIconColor,
        onRegistrationSubmit: handleOnboardingRegistrationSubmit,
        onLoginSubmit: handleOnboardingLoginSubmit,
        // After registering, show the carousel's login screen (same as
        // template_a) rather than advancing past it.
        showLoginAfterRegistration: true,
        onForgotPasswordTap: _handleForgotPasswordTap,
        onPushNotificationChanged: _handlePushNotificationChanged,
        onNewsletterSubscribe: _handleNewsletterSubscribe,
      );

  /// The selected account-choice card's icon box is filled with the primary
  /// color (the package default is the secondary).
  static Color _accountChoiceIconColor(BuildContext context) =>
      Theme.of(context).colorScheme.primary;

  static void _handleForgotPasswordTap(BuildContext context, WidgetRef ref) {
    context.pushNamed(AppRouteConstants.forgotPassword.name);
  }

  /// Persists the onboarding consent screen's push-notification checkbox to
  /// the same backend preference the Settings toggle reads/writes, so a
  /// user who grants/revokes it here without ever reaching Settings doesn't
  /// leave the backend preference stale.
  static void _handlePushNotificationChanged(WidgetRef ref, bool accepted) {
    ref
        .read(settingsControllerProvider.notifier)
        .saveNotificationPrefs(notificationsOverride: accepted);
  }

  /// Persists the newsletter subscription the moment the user taps `next`
  /// on a consent screen with it checked (the package fires this before
  /// advancing, so it doesn't wait for the carousel to finish). Only the
  /// newsletter fields are sent — the push preference is saved separately by
  /// [_handlePushNotificationChanged], and resending a stale value for it
  /// here could overwrite that.
  static void _handleNewsletterSubscribe(WidgetRef ref, String email) {
    unawaited(
      ref
          .read(saveNotificationPrefsUseCaseProvider)
          .call(
            SaveNotificationPrefsParams(
              newsletterSubscribed: true,
              newsletterEmail: email,
            ),
          ),
    );
  }

  static Future<void> _handleButtonAction(
    BuildContext context,
    WidgetRef ref,
    CommonOnboardingButtonModel button,
  ) async {
    switch (button.behavior) {
      case CommonOnboardingButtonBehavior.signin:
        _trackClick(ref, 'sign_in');
        final state = ref.read(onboarding_pkg.onboardingControllerProvider);
        context.pushNamed(
          AppRouteConstants.signIn.name,
          extra: OnboardingResumeParams(
            nextIndex: state.currentIndex + 1,
            totalScreens: state.screens.length,
          ),
        );
        return;
      case CommonOnboardingButtonBehavior.signup:
        _trackClick(ref, 'sign_up');
        context.pushNamed(AppRouteConstants.signUp.name);
        return;
      case CommonOnboardingButtonBehavior.viewTermsOfUse:
        await _openLegalDoc(context, ref, LegalType.termsOfUse, button.label);
        return;
      case CommonOnboardingButtonBehavior.viewPrivacyPolicy:
        await _openLegalDoc(
          context,
          ref,
          LegalType.privacyPolicy,
          button.label,
        );
        return;
      default:
        // Carousel exhausted / `proceed` on the last screen — nothing left
        // for the package to handle internally, so this is flow completion.
        final prefs = ref.read(preferenceManagerProvider);
        await prefs.saveBool(StorageKeys.onboardingCompleted, true);
        if (!context.mounted) return;
        context.goNamed(AppRouteConstants.bottomNavigation.name);
    }
  }

  static void _trackClick(WidgetRef ref, String name) {
    ref
        .read(analyticsServiceProvider)
        .logEvent(
          AnalyticsEvent(category: 'onboarding', action: 'click', name: name),
        );
  }

  static Future<void> _openLegalDoc(
    BuildContext context,
    WidgetRef ref,
    LegalType legalType,
    String title,
  ) async {
    await ref
        .read(legalControllerProvider.notifier)
        .getLegal(
          legalType: legalType,
          onError: (message) {
            if (context.mounted) AppSnackBar.showError(context, message);
          },
        );
    if (!context.mounted) return;

    final legalItems =
        ref.read(legalControllerProvider).legalResponseModel?.data ?? [];
    LegalData? legalData;
    for (final item in legalItems) {
      if (item.key == legalType.name) {
        legalData = item;
        break;
      }
    }
    if (legalData?.action == null || !context.mounted) return;

    await ref
        .read(templateBHandlerProvider)
        .executeAction(context, legalData!.action!, title: title);
  }
}
