/// Centralized storage keys for the entire application
///
/// This class contains all SecureStorage keys for authentication.
class StorageKeys {
  // Private constructor to prevent instantiation
  StorageKeys._();

  // ==================== Authentication (Secure Storage) ====================
  /// Authentication token keys - stored in SecureStorage
  static const String authAccessToken = 'auth_access_token';
  static const String authRefreshToken = 'auth_refresh_token';
  static const String authExpiresIn = 'auth_expires_in';
  static const String authIsLoggedIn = 'auth_is_logged_in';
  static const String authRole = 'auth_role';
  static const String authUserId = 'auth_user_id';

  /// Derived from [authRole] (`UserRole.isAdmin`) whenever it's saved —
  /// stored separately so feature packages that can't depend on `UserRole`
  /// (e.g. `upload_listing`) can still read a plain admin flag. Keep this
  /// key's string value in sync with the matching literal in that package.
  static const String authIsAdmin = 'auth_is_admin';
  static const String isGuestUser = 'is_guest_user';

  // ==================== Device (Shared Preferences) ====================
  /// Device ID for guest authentication - stored once on app startup
  static const String deviceId = 'device_id';

  // ==================== Onboarding ====================
  /// Set once the user reaches/completes the onboarding flow so it is not
  /// re-shown on subsequent launches even if the tenant re-enables it.
  static const String onboardingCompleted = 'onboarding_completed';

  // ==================== Notification Preferences (Shared Preferences) ====================
  /// Local cache of the push-notification preference. Same literal key as
  /// template_a's `StorageKeys.notificationsEnabled` and the onboarding
  /// package's `notificationPrefsCacheKey`.
  static const String notificationsEnabled = 'notifications_enabled';
  static const String newsletterEnabled = 'newsletter_enabled';

  // ==================== Analytics Consent (Shared Preferences) ====================
  /// Whether the user has answered the analytics consent prompt at all.
  /// Distinct from [analyticsConsentGranted] because "unanswered" and
  /// "answered no" must be distinguishable — the prompt is shown once ever.
  static const String analyticsConsentDecided = 'analytics_consent_decided';

  /// The user's one-time analytics consent decision. Only meaningful when
  /// [analyticsConsentDecided] is true. This choice is final — there is no
  /// in-app toggle to change it later.
  static const String analyticsConsentGranted = 'analytics_consent_granted';

  // ==================== Feature: Defect Report ====================
  // Cleared on logout/session-expiry even when the feature is disabled,
  // so a stale selection is never restored after re-enabling the feature.
  static const String defectReportLastSelectedLocation =
      'defect_report_last_selected_location';
}
