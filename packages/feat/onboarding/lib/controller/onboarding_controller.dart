import 'package:common_components/common_components.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:onboarding/data/models/onboarding_screen_model.dart';
import 'package:onboarding/domain/usecase/get_onboarding_screens_usecase.dart';
import 'package:onboarding/state/onboarding_state.dart';
import 'package:permission_handler/permission_handler.dart';

final onboardingControllerProvider =
    NotifierProvider<OnboardingController, OnboardingState>(
      () => OnboardingController(),
    );

class OnboardingController extends Notifier<OnboardingState> {
  GetOnboardingScreensUseCase get _getOnboardingScreensUseCase =>
      ref.read(getOnboardingScreensUseCaseProvider);

  @override
  OnboardingState build() {
    return const OnboardingState();
  }

  Future<void>? _fetchFuture;

  /// Whether the OS permission dialog has already been shown once this
  /// session (from a prior [requestPushNotificationPermission] call). A
  /// single "Don't Allow" only moves `permission_handler`'s status to
  /// `denied`, not `permanentlyDenied`, so [pushNotificationPermanentlyDenied]
  /// alone can't stop the consent screen from firing the native dialog again
  /// right after the user dismissed it. This flag closes that gap.
  bool _askedThisSession = false;
  bool get askedThisSession => _askedThisSession;

  Future<void> loadScreens() {
    return _fetchFuture ??= _fetchScreens();
  }

  Future<void> _fetchScreens() async {
    state = state.copyWith(isLoading: true, error: null);
    final result = await _getOnboardingScreensUseCase.call(const NoParams());
    if (!ref.mounted) return;

    result.fold(
      (error) {
        debugPrint('Onboarding: failed to load screens: $error');
        // Allow a later loadScreens() call to retry instead of permanently
        // caching this failure — otherwise a one-time network blip locks the
        // app into the hardcoded default screens for the rest of the session.
        _fetchFuture = null;
        state = state.copyWith(isLoading: false, error: error.toString());
      },
      (response) {
        // The carousel's whole navigation shape comes from this payload, and
        // it is localised via the `Accept-Language` header — so two devices
        // on different app languages can legitimately receive different
        // screen sets. When Skip/Next misbehaves on one device but not
        // another, this line is the first thing to compare between them.
        if (kDebugMode) {
          debugPrint(
            'Onboarding config: ${response.screens.map((s) => [s.screenType, '[${s.button?.behavior ?? '-'}', if (s.secondaryButton != null) '/${s.secondaryButton!.behavior}', if (s.signinButton != null) '/in:${s.signinButton!.behavior}', if (s.signupButton != null) '/up:${s.signupButton!.behavior}', ']'].join()).join(', ')}',
          );
        }
        state = state.copyWith(
          isLoading: false,
          screens: response.screens,
          currentIndex: 0,
        );
      },
    );
  }

  void reset() {
    _fetchFuture = null;
    state = const OnboardingState();
  }

  void setTermsOfUseAccepted(bool value) {
    state = state.copyWith(termsOfUseAccepted: value);
  }

  void setPrivacyPolicyAccepted(bool value) {
    state = state.copyWith(privacyPolicyAccepted: value);
  }

  void setNewsletterAccepted(bool value) {
    state = state.copyWith(newsletterAccepted: value);
  }

  /// Local-only toggle for unchecking the push-notification consent when
  /// the OS permission is already granted — there's no OS permission to
  /// change in that direction, so this bypasses the app-settings flow in
  /// [OnboardingScreen._handlePushNotificationTap] entirely.
  void setPushNotificationAccepted(bool value) {
    state = state.copyWith(pushNotificationAccepted: value);
  }

  void setNewsletterEmail(String value) {
    state = state.copyWith(newsletterEmail: value);
  }

  /// Reads the OS-level notification permission and syncs the checkbox to
  /// it. Called once when the consent screen with a pushNotification toggle
  /// first appears, and again whenever the app resumes after the user was
  /// sent to app settings — so the checkbox always reflects the real
  /// permission rather than an independent local preference.
  Future<void> syncPushNotificationWithDevicePermission() async {
    final status = await Permission.notification.status;
    final granted = status.isGranted || status.isProvisional;
    state = state.copyWith(pushNotificationAccepted: granted);
    await refreshPushNotificationPermanentlyDenied();
  }

  /// Kept for API compatibility with host apps. This build ships without
  /// Firebase Messaging, so there is no launch-time permission request to
  /// await; it only refreshes the permanently-denied state.
  Future<void> awaitPendingPermissionRequestAndSync() async {
    await refreshPushNotificationPermanentlyDenied();
  }

  /// Refreshes whether the OS will still show its own permission dialog.
  /// `permission_handler`'s `PermissionStatus` distinguishes "never asked /
  /// can prompt again" (denied) from "blocked in system Settings"
  /// (permanentlyDenied/restricted), so that's the source used here.
  Future<void> refreshPushNotificationPermanentlyDenied() async {
    final status = await Permission.notification.status;
    state = state.copyWith(
      pushNotificationPermanentlyDenied:
          status.isPermanentlyDenied || status.isRestricted,
    );
  }

  /// Called when the user taps the push-notification toggle while it's off.
  /// Only routes to app-settings if the native dialog genuinely won't
  /// appear again; otherwise re-triggers the OS prompt in place.
  Future<PermissionStatus> requestPushNotificationPermission() {
    _askedThisSession = true;
    return Permission.notification.request();
  }

  /// Syncs the carousel position when the user swipes directly, bypassing
  /// the button `behavior` path.
  void setCurrentIndex(int index) {
    if (index == state.currentIndex) return;
    if (index < 0 || index >= state.effectiveScreens.length) return;
    _moveTo(index);
  }

  /// Choke point for a plain carousel position change (swipe, button
  /// behavior, and the branch-preserving half of the signin/signup jump
  /// helpers — the branch-swapping half applies the same reset inline
  /// alongside its own `copyWith`). Clears the newsletter checkbox/email
  /// whenever the newsletter consent screen is left, in either direction, so
  /// re-entering it (e.g. via Previous, or swiping back) always starts blank
  /// instead of showing a stale email from earlier in the same onboarding
  /// session.
  void _moveTo(int index) {
    final leavingScreen = state.currentScreen;
    var next = state.copyWith(currentIndex: index);
    // Only the typed-in email is stale/unwanted on return — the checkbox
    // tick itself is a real user choice (subscribed or not) and must survive
    // navigating away and back, same as termsOfUseAccepted/privacyPolicyAccepted
    // do. Clearing newsletterAccepted here was wiping that choice too.
    if (leavingScreen != null &&
        leavingScreen.isConsent &&
        leavingScreen.newsletter == true) {
      next = next.copyWith(newsletterEmail: '');
    }
    state = next;
  }

  /// Applies a button's behavior to the carousel position. Returns false if
  /// the behavior is terminal — signin/signup/view_terms_of_use, or any
  /// forward behavior already on the last screen — and the caller (the
  /// screen widget) should delegate to [OnboardingScreen.onButtonAction].
  bool applyCarouselBehavior(String behavior) {
    final effectiveScreens = state.effectiveScreens;
    switch (behavior) {
      case CommonOnboardingButtonBehavior.previous:
        // The login screen reached via the registration screen's "Already
        // have an account?" link shares its carousel slot with registration
        // (see [OnboardingState.effectiveScreens]) — so a plain index-1 here
        // would skip straight past registration to whatever precedes it
        // (typically accountChoice). Swap back to registration in place
        // first; only a second Previous actually moves the index.
        final current = state.currentScreen;
        if (current != null &&
            current.isLogin &&
            state.preferLoginOverRegistration) {
          state = state.copyWith(preferLoginOverRegistration: false);
          return true;
        }
        if (state.currentIndex > 0) {
          _moveTo(state.currentIndex - 1);
        }
        return true;
      case CommonOnboardingButtonBehavior.signin:
      case CommonOnboardingButtonBehavior.signup:
      case CommonOnboardingButtonBehavior.viewTermsOfUse:
        return false;
      // Skip means "I don't want to sign in/register right now" — so from a
      // login/registration screen it advances to the next `consent`-type
      // screen after the current position, not the next screen of any type
      // (which could just be another auth screen adjacent in carousel
      // order, e.g. register -> login). Same target regardless of whether
      // Skip was tapped from registration or login.
      //
      // Crucially this branch must never `continue next`: that advances a
      // single page, which from registration is exactly the adjacent login
      // screen this branch exists to bypass. When the CMS config has no
      // `consent` screen after the current position, fall back to the first
      // non-auth screen instead of one-page-forward, and only give up (and
      // let the host app finish onboarding) when nothing but auth screens
      // remain.
      case CommonOnboardingButtonBehavior.skip:
        if (state.currentIndex < 0 ||
            state.currentIndex >= effectiveScreens.length) {
          return false;
        }
        final current = effectiveScreens[state.currentIndex];
        if (current.isRegistration || current.isLogin) {
          var target = effectiveScreens.indexWhere(
            (s) => s.isConsent,
            state.currentIndex + 1,
          );
          if (target == -1) {
            target = effectiveScreens.indexWhere(
              (s) => !s.isRegistration && !s.isLogin,
              state.currentIndex + 1,
            );
          }
          if (target != -1) {
            _moveTo(target);
            return true;
          }
          return false;
        }
        continue next;
      // `next`, `proceed`, and any unrecognized behavior all advance the
      // carousel one page at a time — none of them jump straight to the last
      // screen or complete onboarding early. Once already on the last screen
      // there's nowhere left to advance to, so this is unhandled and the
      // caller delegates to the app instead.
      next:
      default:
        if (state.currentIndex < effectiveScreens.length - 1) {
          _moveTo(state.currentIndex + 1);
          return true;
        }
        return false;
    }
  }

  void selectAccountChoice(String key) {
    // Re-picking the same card still has to clear
    // [OnboardingState.preferLoginOverRegistration] — otherwise a user who
    // followed the "Already have an account?" link and then came back to tap
    // "Create account" again would stay parked on the login screen.
    if (key == state.selectedAccountChoiceKey &&
        !state.preferLoginOverRegistration) {
      return;
    }
    state = state.copyWith(
      selectedAccountChoiceKey: key,
      preferLoginOverRegistration: false,
    );
  }

  /// Shows the `login` screen, used by the registration screen's "Already have
  /// an account?" link.
  ///
  /// On the `createAccount` branch `login` is filtered out of the carousel
  /// (see [OnboardingState.effectiveScreens]), so scrolling to it is not an
  /// option — the branch has to swap instead. Registration and login share the
  /// slot, so the swapped screen keeps the same index and no scroll happens.
  bool jumpToLoginScreen() {
    return _showAuthScreen(
      (s) => s.isLogin,
      preferLogin: true,
      debugLabel: 'jumpToLoginScreen',
    );
  }

  /// Mirror of [jumpToLoginScreen] for the login screen's "Register" link.
  bool jumpToRegistrationScreen() {
    return _showAuthScreen(
      (s) => s.isRegistration,
      preferLogin: false,
      debugLabel: 'jumpToRegistrationScreen',
    );
  }

  bool _showAuthScreen(
    bool Function(OnboardingScreenModel) matches, {
    required bool preferLogin,
    required String debugLabel,
  }) {
    // Already in the carousel — just scroll to it.
    final existing = state.effectiveScreens.indexWhere(matches);
    if (existing != -1) {
      _moveTo(existing);
      return true;
    }
    // Filtered out by the current branch: flip the branch, then locate it in
    // the resulting screen list rather than the current one.
    final swapped = state.copyWith(preferLoginOverRegistration: preferLogin);
    final index = swapped.effectiveScreens.indexWhere(matches);
    if (index == -1) {
      debugPrint('Onboarding: $debugLabel found no matching screen');
      return false;
    }
    final leavingScreen = state.currentScreen;
    state =
        leavingScreen != null &&
            leavingScreen.isConsent &&
            leavingScreen.newsletter == true
        ? swapped.copyWith(currentIndex: index, newsletterEmail: '')
        : swapped.copyWith(currentIndex: index);
    return true;
  }
}
