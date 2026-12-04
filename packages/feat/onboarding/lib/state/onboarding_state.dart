import 'package:onboarding/data/models/onboarding_screen_model.dart';

class OnboardingState {
  final bool isLoading;
  final List<OnboardingScreenModel> screens;
  final int currentIndex;

  /// termsOfUse toggle value for the current consent screen. Starts
  /// unchecked — the user must explicitly accept before the consent
  /// screen's proceed button unblocks.
  final bool termsOfUseAccepted;

  /// privacyPolicy toggle value for the current consent screen. Unlike
  /// [termsOfUseAccepted], this is optional — the consent screen's proceed
  /// button never blocks on it.
  final bool privacyPolicyAccepted;

  /// pushNotification opt-in toggle value, synced with the OS-level
  /// notification permission rather than an independent preference.
  final bool pushNotificationAccepted;

  /// Whether the OS will no longer show its own permission dialog (Android
  /// "don't ask again" / iOS after a prior denial) — set from
  /// `permission_handler`'s `PermissionStatus`, distinct from
  /// [pushNotificationAccepted] which only tracks granted vs not. Used to
  /// decide whether tapping the toggle should re-trigger the native prompt
  /// or route the user to app settings instead.
  final bool pushNotificationPermanentlyDenied;

  /// newsletter opt-in checkbox value for the current consent screen.
  /// Checking it reveals an email field in [OnboardingConsentBody].
  final bool newsletterAccepted;

  /// Email entered in the newsletter field, sent along with
  /// [newsletterAccepted] when onboarding completes.
  final String newsletterEmail;

  /// On the `createAccount` branch, whether the carousel's single auth slot
  /// shows `login` instead of `registration`. Flipped by the "Already have an
  /// account?" / "Register" links via
  /// [OnboardingController.jumpToLoginScreen] and
  /// [OnboardingController.jumpToRegistrationScreen]; reset whenever the
  /// account choice is (re)selected.
  final bool preferLoginOverRegistration;

  /// Selected card's `option.key` on an `accountChoice` screen (e.g.
  /// `createAccount`/`withoutAccount`). `null` until the user picks one.
  final String? selectedAccountChoiceKey;
  final String? error;

  static final newsletterEmailRegex = RegExp(r'^.+@.+\..+$');

  const OnboardingState({
    this.isLoading = true,
    this.screens = const [],
    this.currentIndex = 0,
    this.termsOfUseAccepted = false,
    this.privacyPolicyAccepted = false,
    this.pushNotificationAccepted = false,
    this.pushNotificationPermanentlyDenied = false,
    this.newsletterAccepted = false,
    this.newsletterEmail = '',
    this.preferLoginOverRegistration = false,
    this.selectedAccountChoiceKey,
    this.error,
  });

  /// [screens] filtered for display/navigation.
  ///
  /// The `accountChoice` screen picks a branch, and the auth screens belonging
  /// to the branch not taken are dropped from the carousel entirely rather
  /// than merely skipped via an index jump. Filtering rather than jumping
  /// keeps back-navigation and swipes correct with no special-casing, stays
  /// correct if the backend reorders screens, and leaves the page indicator
  /// counting only screens the user can actually reach.
  ///
  /// - `withoutAccount` — account declined: drop `registration` and `login`.
  /// - `createAccount` — the user is registering: drop `login`. Without this,
  ///   `login` sits between `registration` and the consent screens, so
  ///   swiping or pressing Previous back out of consent lands on a login
  ///   screen that was never part of the user's path instead of returning to
  ///   the `registration` screen they came from.
  ///
  /// With `login` filtered out, an in-carousel `jumpToLoginScreen` finds no
  /// target and the host app falls back to its standalone `/sign_in` route.
  /// That is the intended path today — no screen in the tenant config sends a
  /// `signinButton` — but it is what to revisit if the CMS starts sending one.
  List<OnboardingScreenModel> get effectiveScreens {
    switch (selectedAccountChoiceKey) {
      case 'withoutAccount':
        return screens
            .where((screen) => !screen.isRegistration && !screen.isLogin)
            .toList();
      case 'createAccount':
        // Exactly one auth screen occupies the slot. Because `registration`
        // and `login` are adjacent in `screens`, filtering one leaves the
        // other at the same effective index — so the auth links can swap the
        // screen in place without scrolling.
        return preferLoginOverRegistration
            ? screens.where((screen) => !screen.isRegistration).toList()
            : screens.where((screen) => !screen.isLogin).toList();
      default:
        return screens;
    }
  }

  OnboardingScreenModel? get currentScreen =>
      currentIndex >= 0 && currentIndex < effectiveScreens.length
      ? effectiveScreens[currentIndex]
      : null;

  /// Whether [newsletterEmail] is a well-formed email address — used both to
  /// gate the consent screen's proceed button while [newsletterAccepted] is
  /// true, and to decide whether the newsletter checkbox itself renders as
  /// checked (it only shows checked once a valid email has been entered).
  bool get isNewsletterEmailValid =>
      newsletterEmailRegex.hasMatch(newsletterEmail.trim());

  bool get blocksProceed {
    final screen = currentScreen;
    if (screen == null) return false;

    final isRequired =
        screen.checkboxRequired ??
        (screen.isCombinedConsent || screen.termsOfUse == true);

    final consentBlocksProceed =
        screen.isConsent &&
        isRequired &&
        (screen.isCombinedConsent
            ? !(termsOfUseAccepted && privacyPolicyAccepted)
            : screen.termsOfUse == true
            ? !termsOfUseAccepted
            : screen.privacyPolicy == true
            ? !privacyPolicyAccepted
            : screen.pushNotification == true
            ? !pushNotificationAccepted
            : screen.newsletter == true && !newsletterAccepted);

    final newsletterBlocksProceed =
        screen.isConsent &&
        screen.newsletter == true &&
        newsletterAccepted &&
        !isNewsletterEmailValid;

    final accountChoiceBlocksProceed =
        screen.isAccountChoice && selectedAccountChoiceKey == null;

    return consentBlocksProceed ||
        newsletterBlocksProceed ||
        accountChoiceBlocksProceed;
  }

  OnboardingState copyWith({
    bool? isLoading,
    List<OnboardingScreenModel>? screens,
    int? currentIndex,
    bool? termsOfUseAccepted,
    bool? privacyPolicyAccepted,
    bool? pushNotificationAccepted,
    bool? pushNotificationPermanentlyDenied,
    bool? newsletterAccepted,
    String? newsletterEmail,
    bool? preferLoginOverRegistration,
    String? selectedAccountChoiceKey,
    String? error,
  }) {
    return OnboardingState(
      isLoading: isLoading ?? this.isLoading,
      screens: screens ?? this.screens,
      currentIndex: currentIndex ?? this.currentIndex,
      termsOfUseAccepted: termsOfUseAccepted ?? this.termsOfUseAccepted,
      privacyPolicyAccepted:
          privacyPolicyAccepted ?? this.privacyPolicyAccepted,
      pushNotificationAccepted:
          pushNotificationAccepted ?? this.pushNotificationAccepted,
      pushNotificationPermanentlyDenied:
          pushNotificationPermanentlyDenied ??
          this.pushNotificationPermanentlyDenied,
      newsletterAccepted: newsletterAccepted ?? this.newsletterAccepted,
      newsletterEmail: newsletterEmail ?? this.newsletterEmail,
      preferLoginOverRegistration:
          preferLoginOverRegistration ?? this.preferLoginOverRegistration,
      selectedAccountChoiceKey:
          selectedAccountChoiceKey ?? this.selectedAccountChoiceKey,
      error: error ?? this.error,
    );
  }
}
