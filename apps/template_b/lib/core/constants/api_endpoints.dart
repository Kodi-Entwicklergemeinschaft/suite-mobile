/// Centralized API endpoints for the entire application
/// Backend API endpoints.
class ApiEndpoints {
  // Private constructor to prevent instantiation
  ApiEndpoints._();

  /// Base API path
  static const String apiBase = '/api';

  // ==================== Authentication ====================
  /// Authentication endpoints
  static const String authBase = '$apiBase/auth';
  static const String authLogin = '$authBase/login';
  static const String authRegister = '$authBase/register';
  static const String authRefresh = '$authBase/refresh';
  static const String authLogout = '$authBase/logout';
  static const String authPasswordReset = '$authBase/password-reset/request';
  static const String authChangePassword = '$authBase/change-password';
  static const String authGuestLogin = '$authBase/guest';
  static const String authGuestRegister = '$authBase/guest/register';

  // ==================== Theme ====================
  /// Theme configuration endpoints
  static const String themeBase = '$apiBase/app-config/theme';
  static const String themeConfig = themeBase;

  // ==================== Profile ====================
  /// Profile endpoints
  static const String profileBase = '$apiBase/users';
  static const String profileGet = '$profileBase/profile';
  static const String profileUpdate = '$profileBase/profile';
  static const String profileDelete = profileBase;
  static const String profileChangePassword = '$profileBase/change-password';
  static const String emailChangeRequest =
      '$profileBase/me/email/request-change';
  static const String emailChangeConfirm =
      '$profileBase/me/email/confirm-change';

  // ==================== Home ====================
  /// Home endpoints
  static const String homeConfig = '$apiBase/home/config';
  static const String localityToggle = '$apiBase/localities/toggle';

  // ==================== SERVICES ====================
  /// Service endpoints
  static const String serviceConfig = '$apiBase/app-config/services';

  // ==================== BOTTOM NAV BAR ====================
  /// Bottom nav endpoint

  static const String bottomNavConfig = '$apiBase/app-config/bottom-nav';

  // ==================== DAHBOARD ====================
  /// dashboard endpoint

  static const String dashboardConfig = '$apiBase/app-config/dashboard';

  // ==================== PARKING ====================
  /// parking spaces endpoint
  static const String parkingSpaces = '$apiBase/parking/spaces';

  // ==================== SHORT CODE ====================
  /// short code endpoint

  static const String shortCodeConfig = '$apiBase/auth/ott/session';

  // ==================== IMAGE UPLOAD / DELETE ====================
  /// image upload endpoint
  static const String imageUpload = '$apiBase/users/media/upload';

  /// image delete endpoint
  static const String imageDelete = '$apiBase/users/media/delete';

  // ==================== FEEDBACK ====================
  /// feedback endpoint

  static const String feedbackConfig = '$apiBase/support/feedback';

  // ==================== CONTACT US ====================
  /// contact us endpoint

  static const String contactUsConfig = '$apiBase/support/contact-us';

  // ==================== LEGAL ====================
  /// legal config endpoint (imprint, privacy policy, terms of use)
  static const String legalConfig = '$apiBase/app-config/legal';

  // ==================== FAQ ====================
  /// FAQ endpoint

  static const String faqConfig = '$apiBase/support/faq';

  // ==================== FAVOURITES ====================
  static const String favouriteBase = '$apiBase/listings';
  static const String favouriteSuffix = '/favorite';
  static const String getFavourites = '$apiBase/listings/me/favorites';

  // ==================== POLL VOTING ====================
  /// Cast/retract a vote on a poll-type listing — `POST` with
  /// `{ "optionId": ... }` casts (or switches) the current user's vote,
  /// `DELETE` (no body) retracts it.
  static const String pollVoteSuffix = '/vote';

  // ==================== LISTING PAGE FILTERS ====================
  /// Config-driven filters for the listing page
  static const String listingPageFiltersConfig =
      '$apiBase/app-config/listing-page-filters';

  // ==================== ONBOARDING ====================
  /// Onboarding screens config endpoint
  static const String onboardingScreensConfig =
      '$apiBase/app-config/onboarding/screens';

  // ==================== PROFILE PAGE CONFIG ====================
  /// Config-driven action items shown below Settings on the profile page
  static const String profilePageConfig = '$apiBase/app-config/profile-page';

  // ==================== ANALYTICS ====================
  /// Matomo analytics config endpoint — returns { isEnabled, matomoUrl, siteId }
  static const String analyticsConfig = '$apiBase/app-config/analytics';

  // ==================== LANGUAGE ====================
  /// Languages enabled for the user's city — { defaultLanguage, enabledLanguages }
  static const String cityLanguages = '$apiBase/city/languages';

  // ==================== ME / PREFERENCES ====================
  /// Current user's preferences, including preferredLanguage and
  /// notification/newsletter settings (GET and PATCH)
  static const String mePreferences = '$apiBase/me/preferences';
}
