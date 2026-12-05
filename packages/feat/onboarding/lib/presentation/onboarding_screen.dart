import 'dart:async';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:theme/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:locale/locale.dart';
import 'package:onboarding/controller/onboarding_controller.dart';
import 'package:onboarding/data/models/onboarding_screen_model.dart';
import 'package:onboarding/data/models/onboarding_submit_result.dart';
import 'package:onboarding/domain/persist_push_notification_preference.dart';
import 'package:onboarding/presentation/utils/onboarding_button_metrics.dart';
import 'package:onboarding/presentation/utils/onboarding_dark_assets.dart';
import 'package:onboarding/presentation/utils/onboarding_scale.dart';
import 'package:onboarding/presentation/widgets/onboarding_account_choice_body.dart';
import 'package:onboarding/presentation/widgets/onboarding_auth_body.dart';
import 'package:onboarding/presentation/widgets/onboarding_consent_body.dart';
import 'package:onboarding/presentation/widgets/onboarding_content_body.dart';
import 'package:onboarding/presentation/widgets/onboarding_dynamic_form_body.dart';
import 'package:onboarding/presentation/widgets/onboarding_page_indicator.dart';
import 'package:onboarding/state/onboarding_state.dart';
import 'package:permission_handler/permission_handler.dart'
    show openAppSettings;

/// Detects a forward SWIPE attempt while [OnboardingState.blocksProceed] is
/// true and bounces the [PageView] back to the current page — the user can
/// still swipe back to fix/skip a required consent, but can't swipe past it
/// to skip it instead.
///
/// This used to be a custom [ScrollPhysics] (`_BackOnlyScrollPhysics`) that
/// clamped any `value > position.pixels` in `applyBoundaryConditions`. That
/// clamp fires for EVERY pixel change in that direction, with no way to
/// distinguish a user drag from `PageController.animateToPage`/`jumpToPage`
/// — both call `ScrollPosition.setPixels`, which always routes through
/// `applyBoundaryConditions` regardless of source (see
/// `scroll_position.dart`'s `setPixels`). So a legitimate forward Button tap
/// (`_handleButton` → `applyCarouselBehavior` → controller's `currentIndex`
/// advances → `animateToPage` fires) landing on a screen whose OWN
/// `blocksProceed` is already true (e.g. a required-consent screen reached
/// via Next) got its own in-flight animation clamped back to the page it
/// started from, right as `blocksProceed` flipped true on arrival — the
/// button visibly did nothing.
///
/// A [ScrollUpdateNotification]'s `dragDetails` is null for any position
/// change NOT driven by an active user gesture (i.e. every
/// `animateTo`/`jumpTo`), and non-null — with a `delta` — while a drag is in
/// progress. That's the actual "is this a swipe, and which way" signal, not
/// direction-of-pixel-change on the resulting metrics. So this only ever
/// reacts to notifications carrying `dragDetails`, leaving controller-driven
/// page changes (any `_handleButton` tap, whatever screen — blocked or not
/// — they land on) completely unaffected.
///
/// Bounces via `jumpToPage` back to [currentIndex] rather than trying to
/// cancel the drag mid-gesture — simpler, and the visual snap-back reads the
/// same as hitting a hard boundary.
bool _handleBackOnlyPageNotification(
  ScrollNotification notification,
  PageController pageController,
  int currentIndex,
) {
  if (notification is! ScrollUpdateNotification) return false;
  final delta = notification.dragDetails?.delta.dx;
  // Horizontal PageView: a negative dx delta drags content leftward, i.e.
  // towards later (forward) pages — that's the direction to reject.
  if (delta != null && delta < 0) {
    pageController.jumpToPage(currentIndex);
  }
  return false;
}

/// Carousel host for the CMS-configured onboarding flow.
///
/// Renders `screens` in array order inside a [PageView] kept in sync with
/// [OnboardingController]'s `currentIndex`. The bottom bar renders up to two
/// CMS-driven buttons per screen — `secondaryButton` (outline, e.g.
/// back/skip) and `button` (filled, e.g. next/proceed) — plus
/// `signinButton`/`signupButton` rendered inline by the `auth` screen body.
///
/// `next`/`previous`/`skip`/`proceed` are resolved internally by moving the
/// carousel. `signin`/`signup` are ALSO resolved internally when the
/// tenant's config includes a `login`/`registration` screen — the tap jumps
/// straight to it in-carousel (see [OnboardingController.jumpToLoginScreen]/
/// [OnboardingController.jumpToRegistrationScreen]) rather than leaving the
/// carousel, since that's now the fuller-featured place to actually sign
/// in/up. Every other tap — `signin`/`signup` when no such screen exists,
/// `view_terms_of_use`, `view_privacy_policy`, and reaching the end of the
/// carousel — is handed to [onButtonAction], which the host app must
/// implement, since none of those destinations (a separate sign-in route,
/// legal webview, the app's own shell) are known to this package.
class OnboardingScreen extends CommonOnboardingScreen {
  final FutureOr<void> Function(
    BuildContext context,
    WidgetRef ref,
    CommonOnboardingButtonModel button,
  )
  onButtonActionCallback;

  /// Resolves the color for the secondary/previous button's outline and
  /// label. Each host app decides which of its theme colors this should be
  /// — this package has no opinion beyond falling back to [AppButton]'s own
  /// default (`colorScheme.primary`) when the app doesn't pass one. Resolved
  /// lazily at build time (rather than a plain [Color]) since it typically
  /// depends on [BuildContext] (e.g. `Theme.of(context).colorScheme...`),
  /// which isn't available yet when this widget is constructed.
  final Color? Function(BuildContext context)? secondaryButtonColor;

  /// Resolves the fill color for the BE-driven primary button (`button` —
  /// e.g. Next/Done). Same rationale as [secondaryButtonColor]: each host
  /// app decides which theme color this should be, falling back to
  /// [AppButton]'s own default (`colorScheme.primary`) when not supplied.
  final Color? Function(BuildContext context)? primaryButtonColor;

  /// Fill of the selected account-choice card's icon box. Falls back to the
  /// tenant secondary color when the host doesn't pass one.
  final Color? Function(BuildContext context)? accountChoiceIconColor;

  /// Fired whenever the push-notification consent value changes — synced
  /// from the OS permission (see [OnboardingController.syncPushNotificationWithDevicePermission])
  /// rather than a plain toggle. Lets the host app persist the preference to
  /// its backend immediately instead of only at [onButtonAction]'s terminal
  /// step, so a user who grants/revokes the OS permission but never reaches
  /// the end of the carousel doesn't leave the backend preference stale.
  final void Function(WidgetRef ref, bool accepted)? onPushNotificationChanged;

  final FutureOr<OnboardingSubmitResult> Function(
    WidgetRef ref,
    Map<String, String> values,
  )?
  onRegistrationSubmit;

  /// Same as [onRegistrationSubmit] but for the `login` screen.
  final FutureOr<OnboardingSubmitResult> Function(
    WidgetRef ref,
    Map<String, String> values,
  )?
  onLoginSubmit;

  final void Function(WidgetRef ref, String email)? onNewsletterSubscribe;

  final void Function(BuildContext context, WidgetRef ref)? onForgotPasswordTap;

  final Color? Function(BuildContext context)? fieldFillColorDark;
  final Color? Function(BuildContext context)? fieldHintColorDark;
  final Color? Function(BuildContext context)? fieldFillColorLight;
  final Color? Function(BuildContext context)? fieldHintColorLight;

  /// Reference size this screen's `.w`/`.h`/`.sp`/`.r` values scale against
  /// (see [OnboardingScale]). Each host app should pass whatever size its
  /// own onboarding design was built at — templates aren't guaranteed to
  /// share one design, so this must NOT be assumed to match the host app's
  /// own top-level `ScreenUtilInit.designSize`. Defaults to
  /// [OnboardingScale.defaultDesignSize] (template_a's) when omitted.
  final Size designSize;

  /// Opt-in: after a successful registration, swap to the carousel's login
  /// screen instead of advancing to the next screen. Falls back to advancing
  /// when the tenant has no login screen. Off by default.
  final bool showLoginAfterRegistration;

  /// When true, `logoImageDark` / `imageDark` / `iconDark` are used in dark
  /// mode (falling back to the light key, and vice versa). Default false:
  /// the `…Dark` keys are ignored (template_a is always dark).
  final bool useDarkAssetVariants;

  const OnboardingScreen({
    super.key,
    required this.onButtonActionCallback,
    this.secondaryButtonColor,
    this.primaryButtonColor,
    this.accountChoiceIconColor,
    this.onPushNotificationChanged,
    this.onRegistrationSubmit,
    this.onLoginSubmit,
    this.onNewsletterSubscribe,
    this.onForgotPasswordTap,
    this.fieldFillColorDark,
    this.fieldHintColorDark,
    this.fieldFillColorLight,
    this.fieldHintColorLight,
    this.designSize = OnboardingScale.defaultDesignSize,
    this.showLoginAfterRegistration = false,
    this.useDarkAssetVariants = false,
  });

  @override
  String? get screenName => 'onboarding';

  @override
  FutureOr<void> onButtonAction(
    BuildContext context,
    WidgetRef ref,
    CommonOnboardingButtonModel button,
  ) => onButtonActionCallback(context, ref, button);

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends BaseStatefulWidgetState<OnboardingScreen>
    with WidgetsBindingObserver {
  final _pageController = PageController();

  // Set right before sending the user to app settings to change the device
  // notification permission — re-synced on the next resume.
  bool _sentToAppSettings = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final controller = ref.read(onboardingControllerProvider.notifier);
      await controller.loadScreens();
      if (!mounted) return;
      await controller.syncPushNotificationWithDevicePermission();
      // requestPermission() triggered at app launch may still be waiting on
      // the user — pick up its result the moment it resolves rather than
      // only re-checking on app resume.
      controller.awaitPendingPermissionRequestAndSync();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _sentToAppSettings && mounted) {
      _sentToAppSettings = false;
      ref
          .read(onboardingControllerProvider.notifier)
          .syncPushNotificationWithDevicePermission();
    }
  }

  Future<void> _handlePushNotificationTap() async {
    trackEvent(
      const AnalyticsEvent(
        category: 'onboarding',
        action: 'push_notification_tap',
        name: 'push_notification',
      ),
    );

    final controller = ref.read(onboardingControllerProvider.notifier);

    // Permission is already granted at the OS level — unchecking here is a
    // local preference change only. There's nothing to ask the OS to change
    // (the app can't revoke its own notification permission), so skip the
    // settings round-trip entirely; the state change alone is picked up by
    // the ref.listen in build() and persisted to the backend.
    if (ref.read(onboardingControllerProvider).pushNotificationAccepted) {
      controller.setPushNotificationAccepted(false);
      return;
    }

    // The checkbox can read `pushNotificationAccepted == false` here even
    // though the OS permission is genuinely granted — e.g. the user just
    // unchecked this same box above (a local-only preference change, see
    // the branch just above), and is now re-checking it in the same
    // session. Re-sync against the live OS status before deciding whether
    // a dialog is needed at all: if the OS already grants it, re-checking
    // is a local preference flip only, same as unchecking — routing that
    // through either the native permission prompt or the "open settings?"
    // dialog below would be showing a dialog for a permission the user has
    // already granted.
    await controller.syncPushNotificationWithDevicePermission();
    if (!mounted) return;
    if (ref.read(onboardingControllerProvider).pushNotificationAccepted) {
      return;
    }

    // Native OS dialog will still appear on a genuine first ask — trigger it
    // directly instead of bouncing the user out to app settings. Once we've
    // asked this session (here, via requestPushNotificationPermission),
    // a plain "denied" won't reopen the OS dialog even though it isn't
    // `permanentlyDenied` yet, so route to app settings instead of calling
    // the OS prompt again right after the user just dismissed it.
    final state = ref.read(onboardingControllerProvider);
    if (!state.pushNotificationPermanentlyDenied &&
        !controller.askedThisSession) {
      await controller.requestPushNotificationPermission();
      await controller.syncPushNotificationWithDevicePermission();
      return;
    }

    final shouldOpenSettings = await _showEnableNotificationsDialog();
    if (shouldOpenSettings != true || !mounted) return;
    _sentToAppSettings = true;
    await openAppSettings();
  }

  Future<bool?> _showEnableNotificationsDialog() {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dialogTheme = Theme.of(dialogContext);
        final dialogBackgroundColor = dialogTheme.scaffoldBackgroundColor;
        final onDialogBackgroundColor = dialogTheme.colorScheme.onSurface;
        return AlertDialog(
          backgroundColor: dialogBackgroundColor,
          title: CommonText(
            titleText: 'onboarding_push_notification_dialog_title'.tr,
            textStyle: dialogTheme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: onDialogBackgroundColor,
            ),
          ),
          content: CommonText(
            titleText: 'onboarding_push_notification_dialog_body'.tr,
            textStyle: dialogTheme.textTheme.bodyMedium?.copyWith(
              color: onDialogBackgroundColor,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: CommonText(
                titleText: 'onboarding_push_notification_dialog_cancel'.tr,
                textStyle: TextStyle(
                  color: onDialogBackgroundColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: CommonText(
                titleText: 'onboarding_push_notification_dialog_confirm'.tr,
                textStyle: TextStyle(
                  color: onDialogBackgroundColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _handleTermsOfUseToggle(bool value) {
    trackEvent(
      AnalyticsEvent(
        category: 'onboarding',
        action: 'terms_of_use_toggle',
        name: value ? 'accepted' : 'unaccepted',
      ),
    );
    ref
        .read(onboardingControllerProvider.notifier)
        .setTermsOfUseAccepted(value);
  }

  void _handlePrivacyPolicyToggle(bool value) {
    trackEvent(
      AnalyticsEvent(
        category: 'onboarding',
        action: 'privacy_policy_toggle',
        name: value ? 'accepted' : 'unaccepted',
      ),
    );
    ref
        .read(onboardingControllerProvider.notifier)
        .setPrivacyPolicyAccepted(value);
  }

  Future<void> _handleViewTermsOfUseTap(OnboardingScreenModel screen) async {
    trackEvent(
      const AnalyticsEvent(
        category: 'onboarding',
        action: 'view_terms_of_use_tap',
        name: 'view_terms_of_use',
      ),
    );
    await widget.onButtonAction(
      context,
      ref,
      CommonOnboardingButtonModel(
        behavior: CommonOnboardingButtonBehavior.viewTermsOfUse,

        label:
            (screen.isCombinedConsent
                ? screen.termsOfUseHeading
                : screen.heading) ??
            '',
      ),
    );
  }

  Future<void> _handleViewPrivacyPolicyTap(OnboardingScreenModel screen) async {
    trackEvent(
      const AnalyticsEvent(
        category: 'onboarding',
        action: 'view_privacy_policy_tap',
        name: 'view_privacy_policy',
      ),
    );
    await widget.onButtonAction(
      context,
      ref,
      CommonOnboardingButtonModel(
        behavior: CommonOnboardingButtonBehavior.viewPrivacyPolicy,
        label: screen.privacyPolicyHeading ?? 'privacy_policy'.tr,
      ),
    );
  }

  static const _noHandlerResult = OnboardingSubmitResult.failure(null);

  Future<OnboardingSubmitResult> _handleRegistrationSubmit(
    Map<String, String> values,
  ) async {
    trackEvent(
      const AnalyticsEvent(
        category: 'onboarding',
        action: 'registration_submit',
        name: 'registration',
      ),
    );
    final result =
        await widget.onRegistrationSubmit?.call(ref, values) ??
        _noHandlerResult;
    if (result.success) {
      final shownLogin =
          widget.showLoginAfterRegistration &&
          ref.read(onboardingControllerProvider.notifier).jumpToLoginScreen();
      if (!shownLogin) _advanceAfterSubmit();
    }
    return result;
  }

  Future<OnboardingSubmitResult> _handleLoginSubmit(
    Map<String, String> values,
  ) async {
    trackEvent(
      const AnalyticsEvent(
        category: 'onboarding',
        action: 'login_submit',
        name: 'login',
      ),
    );
    final result =
        await widget.onLoginSubmit?.call(ref, values) ?? _noHandlerResult;
    if (result.success) _advanceAfterSubmit();
    return result;
  }

  void _advanceAfterSubmit() {
    ref
        .read(onboardingControllerProvider.notifier)
        .applyCarouselBehavior(CommonOnboardingButtonBehavior.next);
  }

  void _maybeSaveNewsletterSubscription() {
    final state = ref.read(onboardingControllerProvider);
    final screen = state.currentScreen;
    if (screen == null || !screen.isConsent || screen.newsletter != true) {
      return;
    }
    if (!state.newsletterAccepted || !state.isNewsletterEmailValid) return;
    widget.onNewsletterSubscribe?.call(ref, state.newsletterEmail.trim());
  }

  void _handleButton(CommonOnboardingButtonModel? button) {
    if (button == null) return;
    final controller = ref.read(onboardingControllerProvider.notifier);

    trackEvent(
      AnalyticsEvent(
        category: 'onboarding',
        action: 'button_click',
        name: button.behavior,
      ),
    );

    _maybeSaveNewsletterSubscription();

    // Plain carousel navigation (next/skip/previous/proceed) always just
    // advances/retreats one page — try this first so it takes priority over
    // the signin/signup jump-to-screen behavior below. Otherwise a
    // register/login screen's own Skip button would need its `behavior` to
    // come through as exactly "skip"/"next"; if the CMS ever sends
    // "signin"/"signup" for that button instead (e.g. copy-pasted from an
    // auth screen's config), it would incorrectly jump to login/registration
    // instead of advancing to the next screen in the carousel.
    final handledByCarousel = controller.applyCarouselBehavior(button.behavior);

    if (handledByCarousel) return;

    if (button.behavior == CommonOnboardingButtonBehavior.signin &&
        controller.jumpToLoginScreen()) {
      return;
    }
    if (button.behavior == CommonOnboardingButtonBehavior.signup &&
        controller.jumpToRegistrationScreen()) {
      return;
    }

    widget.onButtonAction(context, ref, button);
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingDarkAssetsScope(
      enabled: widget.useDarkAssetVariants,
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    // Must run before anything below reads `.w`/`.h`/`.sp`/`.r` — those
    // extensions (see onboarding_scale.dart) read whatever this last set,
    // so it needs refreshing against *this* context's MediaQuery on every
    // build rather than relying on a value some other screen left behind.
    OnboardingScale.attach(context, designSize: widget.designSize);

    final state = ref.watch(onboardingControllerProvider);

    ref.listen<OnboardingState>(onboardingControllerProvider, (previous, next) {
      // Empty config after load → nothing to show, let the app decide.
      // But only for a genuinely empty CMS config (`error == null`) — a
      // fetch that failed (network blip, or an auth error e.g. an expired
      // session) also leaves `screens` empty, and must NOT be treated the
      // same way: the app-level auth layer may still have its own recovery
      // in flight for that failure (e.g. a session-expired dialog deciding
      // where to send the user next), and this proceeding early would race
      // it — navigating away out from under it and leaving it to act on an
      // already-disposed screen.
      if (!next.isLoading && next.screens.isEmpty && next.error == null) {
        widget.onButtonAction(
          context,
          ref,
          CommonOnboardingButtonModel(
            behavior: CommonOnboardingButtonBehavior.proceed,
          ),
        );
        return;
      }

      if (previous?.currentIndex != next.currentIndex &&
          _pageController.hasClients) {
        final from = previous?.currentIndex;
        // `animateToPage` scrolls THROUGH every page between `from` and the
        // target, and [PageView.onPageChanged] fires for each one it settles
        // past — each firing calls `setCurrentIndex`, overwriting the very
        // index we're animating towards. A Skip from registration (2 -> 4)
        // therefore lands on the login screen at index 3: precisely the screen
        // Skip exists to bypass. Whether an intermediate page registers
        // depends on scroll/frame timing, which is why this reproduced on some
        // devices and not others.
        //
        // `jumpToPage` crosses no intermediate pages, so `onPageChanged` fires
        // once with the final index. Multi-page moves are always deliberate
        // jumps (skip, signin/signup), never a swipe, so nothing visual is
        // lost; adjacent moves keep their animation.
        if (from == null || (next.currentIndex - from).abs() > 1) {
          _pageController.jumpToPage(next.currentIndex);
        } else {
          _pageController.animateToPage(
            next.currentIndex,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        }
      }
      if (previous != null &&
          previous.pushNotificationAccepted != next.pushNotificationAccepted) {
        if (widget.onPushNotificationChanged != null) {
          widget.onPushNotificationChanged!(ref, next.pushNotificationAccepted);
        } else {
          // Host app didn't supply its own persistence — default to saving
          // it ourselves so the backend never silently drifts from the
          // checkbox (see [persistPushNotificationPreference]'s doc comment).
          unawaited(
            persistPushNotificationPreference(
              ref,
              next.pushNotificationAccepted,
            ),
          );
        }
      }
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (state.isLoading) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          body: Center(
            child: CommonCircularProgessIndicator(
              color: widget.secondaryButtonColor?.call(context),
            ),
          ),
        ),
      );
    }

    if (state.screens.isEmpty) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: const Scaffold(body: SizedBox.shrink()),
      );
    }

    final effectiveScreens = state.effectiveScreens;
    final currentScreen = state.currentScreen;
    final hideBottomChrome =
        MediaQuery.viewInsetsOf(context).bottom > 0 &&
        currentScreen != null &&
        (currentScreen.isRegistration || currentScreen.isLogin);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  // Physics stays plain PageScrollPhysics always — see
                  // _handleBackOnlyPageNotification's doc comment for why a
                  // direction-clamping ScrollPhysics broke Button-driven
                  // (animateToPage/jumpToPage) navigation. Only a real
                  // forward drag gets bounced back here.
                  onNotification: state.blocksProceed
                      ? (notification) => _handleBackOnlyPageNotification(
                          notification,
                          _pageController,
                          state.currentIndex,
                        )
                      : (_) => false,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: effectiveScreens.length,
                    onPageChanged: (index) => ref
                        .read(onboardingControllerProvider.notifier)
                        .setCurrentIndex(index),
                    itemBuilder: (context, index) => Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                      child: _buildScreenBody(
                        context,
                        effectiveScreens[index],
                        index,
                      ),
                    ),
                  ),
                ),
              ),
              // While the keyboard is open on a login/registration form, hide
              // the indicator and Zurück/Überspringen row: they would sit
              // right above the keyboard, steal form space and invite
              // accidental taps; the form's own submit button is the action.
              if (!hideBottomChrome) ...[
                if (effectiveScreens.length > 1)
                  Padding(
                    padding: EdgeInsets.only(top: 8.h, bottom: 12.h),
                    child: OnboardingPageIndicator(
                      count: effectiveScreens.length,
                      currentIndex: state.currentIndex,
                      color: widget.secondaryButtonColor?.call(context),
                    ),
                  ),
                _buildBottomBar(state),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScreenBody(
    BuildContext context,
    OnboardingScreenModel screen,
    int index,
  ) {
    // `screenType` alone isn't a unique fallback for `consent` — a tenant can
    // have several consent screens (terms, privacy, push, newsletter), and
    // without `id` they'd all collide on the same key. That collision let
    // PageView/Flutter reuse the same OnboardingConsentBody State (and its
    // long-lived TextEditingController) across screens, so the newsletter
    // email field could still show stale text after navigating to another
    // consent screen and back. `index` is stable for a given render of
    // `effectiveScreens` and unique per screen, so it's a safe fallback.
    final screenKey = ValueKey(screen.id ?? '${screen.screenType}_$index');
    if (screen.isAccountChoice) {
      return OnboardingAccountChoiceBody(
        key: screenKey,
        screen: screen,
        accentColor: widget.secondaryButtonColor?.call(context),
        selectedIconColor: widget.accountChoiceIconColor?.call(context),
        onOptionSelected: (key) => ref
            .read(onboardingControllerProvider.notifier)
            .selectAccountChoice(key),
      );
    }
    if (screen.isRegistration) {
      return OnboardingDynamicFormBody(
        key: screenKey,
        screen: screen,
        showLoginLink: true,
        onLoginLinkTap: () =>
            ref.read(onboardingControllerProvider.notifier).jumpToLoginScreen(),
        onSubmit: _handleRegistrationSubmit,
        submitButtonColor: widget.primaryButtonColor?.call(context),
        fieldFillColorDark: widget.fieldFillColorDark?.call(context),
        fieldHintColorDark: widget.fieldHintColorDark?.call(context),
        fieldFillColorLight: widget.fieldFillColorLight?.call(context),
        fieldHintColorLight: widget.fieldHintColorLight?.call(context),
      );
    }
    if (screen.isLogin) {
      return OnboardingDynamicFormBody(
        key: screenKey,
        screen: screen,
        showLoginLink: false,
        showRegisterLink: true,
        onRegisterLinkTap: () => ref
            .read(onboardingControllerProvider.notifier)
            .jumpToRegistrationScreen(),
        showForgotPasswordLink: widget.onForgotPasswordTap != null,
        onForgotPasswordTap: widget.onForgotPasswordTap == null
            ? null
            : () => widget.onForgotPasswordTap!(context, ref),
        onSubmit: _handleLoginSubmit,
        submitButtonColor: widget.primaryButtonColor?.call(context),
        fieldFillColorDark: widget.fieldFillColorDark?.call(context),
        fieldHintColorDark: widget.fieldHintColorDark?.call(context),
        fieldFillColorLight: widget.fieldFillColorLight?.call(context),
        fieldHintColorLight: widget.fieldHintColorLight?.call(context),
      );
    }
    if (screen.isConsent) {
      return OnboardingConsentBody(
        key: screenKey,
        screen: screen,
        onPushNotificationTap: _handlePushNotificationTap,
        onTermsOfUseToggle: _handleTermsOfUseToggle,
        onViewTermsOfUseTap: () => _handleViewTermsOfUseTap(screen),
        onPrivacyPolicyToggle: _handlePrivacyPolicyToggle,
        onViewPrivacyPolicyTap: () => _handleViewPrivacyPolicyTap(screen),
        accentColor: widget.secondaryButtonColor?.call(context),
        fieldFillColorDark: widget.fieldFillColorDark?.call(context),
        fieldHintColorDark: widget.fieldHintColorDark?.call(context),
        fieldFillColorLight: widget.fieldFillColorLight?.call(context),
        fieldHintColorLight: widget.fieldHintColorLight?.call(context),
      );
    }
    if (screen.isAuth) {
      return OnboardingAuthBody(
        screen: screen,
        signInColor: widget.primaryButtonColor?.call(context),
        signUpColor: widget.secondaryButtonColor?.call(context),
        onSignIn: () => _handleButton(
          screen.signinButton ??
              CommonOnboardingButtonModel(
                behavior: CommonOnboardingButtonBehavior.signin,
              ),
        ),
        onSignUp: () => _handleButton(
          screen.signupButton ??
              CommonOnboardingButtonModel(
                behavior: CommonOnboardingButtonBehavior.signup,
              ),
        ),
      );
    }
    return OnboardingContentBody(screen: screen);
  }

  Widget _buildBottomBar(OnboardingState state) {
    final screen = state.currentScreen;
    if (screen == null) return SizedBox(height: 16.h);

    // BE sends `secondaryButton` on most screens; when it's absent and this
    // isn't the first screen, fall back to a default "Previous" button so
    // the user is never stuck without a way back.
    final secondaryButton =
        screen.secondaryButton ??
        (state.currentIndex > 0
            ? CommonOnboardingButtonModel(
                label: 'onboarding_previous'.tr,
                behavior: CommonOnboardingButtonBehavior.previous,
              )
            : null);
    final button = screen.button;
    if (secondaryButton == null && button == null) {
      return SizedBox(height: 16.h);
    }

    final blocksProceed = state.blocksProceed;

    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 20.h),
      child: Row(
        children: [
          if (secondaryButton != null)
            Expanded(
              child: AppButton(
                secondaryButton.label,
                type: ButtonType.outline,
                mainAxisSize: MainAxisSize.max,
                height: OnboardingButtonMetrics.height,
                fontSize: OnboardingButtonMetrics.fontSize,
                backgroundColor: widget.secondaryButtonColor?.call(context),
                onPressed: () => _handleButton(secondaryButton),
              ),
            ),
          if (secondaryButton != null && button != null) SizedBox(width: 12.w),
          if (button != null)
            Expanded(
              child: AppButton(
                button.label,
                mainAxisSize: MainAxisSize.max,
                height: OnboardingButtonMetrics.height,
                fontSize: OnboardingButtonMetrics.fontSize,
                disabled: blocksProceed,
                backgroundColor: widget.primaryButtonColor?.call(context),
                disabledBackgroundColor:
                    (widget.primaryButtonColor?.call(context) ??
                            Theme.of(context).colorScheme.primary)
                        .withValues(alpha: 0.3),
                // AppButton picks the disabled label against `surface`, which
                // template_a inverts — use the feature color when set.
                disabledTextColor: context.featureColors.buttonForeground
                    ?.withValues(alpha: 0.6),
                onPressed: () => _handleButton(button),
              ),
            ),
        ],
      ),
    );
  }
}

/// Used in place of [NeverScrollableScrollPhysics] on a consent screen with
/// a required checkbox still unchecked. Blocking scroll outright also
/// blocks swiping back to the *previous* screen — the checkbox only needs
/// to gate moving past [maxPageIndex] (the consent screen itself), so this
/// clamps the scroll position to that page's own pixel offset and otherwise
/// behaves exactly like [PageScrollPhysics].
///
/// Deliberately clamps against [maxPageIndex]'s fixed offset rather than the
/// live `position.pixels` — [OnboardingController.setCurrentIndex] (wired to
/// [PageView.onPageChanged]) flips `currentIndex` to the consent screen
/// partway through the swipe/animation that's still arriving at it, before
/// the transition's pixel offset has caught up. Comparing against live
/// pixels would then block the *remainder* of that same forward move as
/// "past the boundary," freezing the transition mid-swipe instead of
/// letting it land on the consent screen — clamping to the page's own
/// target offset lets arrival complete while still blocking anything
/// beyond it.
class _MaxPageScrollPhysics extends PageScrollPhysics {
  final int maxPageIndex;

  const _MaxPageScrollPhysics({required this.maxPageIndex, super.parent});

  @override
  _MaxPageScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return _MaxPageScrollPhysics(
      maxPageIndex: maxPageIndex,
      parent: buildParent(ancestor),
    );
  }

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    final maxPixels = maxPageIndex * position.viewportDimension;
    if (value > maxPixels) {
      return value - maxPixels;
    }
    return super.applyBoundaryConditions(position, value);
  }
}
