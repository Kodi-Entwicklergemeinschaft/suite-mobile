class SettingsState {
  final bool isDarkMode;

  /// Whether the OS notification permission is currently granted (or
  /// provisional — treated the same). The toggle's displayed value is the
  /// combination of this AND [notificationsEnabled], computed by the screen.
  final bool deviceNotificationGranted;

  /// Whether the OS will no longer show its own permission dialog — the
  /// user must be routed to system Settings to change it. `permission_handler`
  /// is the only source that distinguishes this from a plain "denied"
  /// (never asked / can still prompt again).
  final bool deviceNotificationPermanentlyDenied;

  /// The user's saved backend preference for push notifications — what the
  /// Settings toggle actually reflects, distinct from [deviceNotificationGranted]
  /// (the OS-level permission).
  final bool notificationsEnabled;
  final bool newsletterSubscribed;

  /// True only while the initial fetch (screen open) is in flight — drives
  /// the full-screen spinner. Distinct from [isSavingNotificationPrefs],
  /// which covers a toggle-triggered save and only affects that toggle's
  /// own row.
  final bool isLoadingNotificationPrefs;

  /// True while a save triggered by flipping the main notification toggle
  /// is in flight — the toggle shows a small spinner in its place instead
  /// of the whole screen blocking.
  final bool isSavingNotificationPrefs;
  final String? notificationPreference;
  final bool isLoading;

  /// Gates visibility of the waste-calendar-notification toggle
  /// (`/api/me/preferences`'s `wasteCalendarNotificationsEnabled`).
  final bool isWasteCalendarNotificationAvailable;

  /// Backend-saved waste-calendar-notification preference
  /// (`/api/users/me/waste-calendar-notifications-enabled`). The toggle's
  /// displayed value ANDs this with the main notification toggle's effective
  /// value, and is non-interactive whenever the main toggle is off —
  /// computed by SettingsScreen.
  final bool wasteCalendarNotificationsEnabled;

  /// True only while the initial fetch (screen open) is in flight — drives
  /// the full-screen spinner. Distinct from
  /// [isSavingWasteCalendarNotificationPrefs].
  final bool isLoadingWasteCalendarNotificationPrefs;

  /// True while a save triggered by flipping the waste-calendar-notification
  /// toggle is in flight — that toggle shows a small spinner in its place
  /// instead of the whole screen blocking.
  final bool isSavingWasteCalendarNotificationPrefs;

  /// Whether the current tenant has analytics (Matomo) configured/enabled
  /// at all — gates whether the analytics toggle tile shows in Settings.
  /// Distinct from [isAnalyticsEnabled]: a tenant can support analytics
  /// while the user has still opted out.
  final bool isAnalyticsAvailable;

  /// The user's current analytics consent — mirrors
  /// `analyticsConsentProvider` and drives the Settings toggle's on/off
  /// state.
  final bool isAnalyticsEnabled;

  /// App version string, fetched once via `AppInfoController` and shown on
  /// the "version" settings tile.
  final String? appVersion;

  SettingsState({
    this.isDarkMode = true,
    this.deviceNotificationGranted = false,
    this.deviceNotificationPermanentlyDenied = false,
    this.notificationsEnabled = false,
    this.newsletterSubscribed = false,
    this.isLoadingNotificationPrefs = false,
    this.isSavingNotificationPrefs = false,
    this.notificationPreference,
    this.isLoading = false,
    this.isWasteCalendarNotificationAvailable = false,
    this.wasteCalendarNotificationsEnabled = false,
    this.isLoadingWasteCalendarNotificationPrefs = false,
    this.isSavingWasteCalendarNotificationPrefs = false,
    this.isAnalyticsAvailable = false,
    this.isAnalyticsEnabled = false,
    this.appVersion,
  });

  SettingsState copyWith({
    bool? isDarkMode,
    bool? deviceNotificationGranted,
    bool? deviceNotificationPermanentlyDenied,
    bool? notificationsEnabled,
    bool? newsletterSubscribed,
    bool? isLoadingNotificationPrefs,
    bool? isSavingNotificationPrefs,
    String? notificationPreference,
    bool? isLoading,
    bool? isWasteCalendarNotificationAvailable,
    bool? wasteCalendarNotificationsEnabled,
    bool? isLoadingWasteCalendarNotificationPrefs,
    bool? isSavingWasteCalendarNotificationPrefs,
    bool? isAnalyticsAvailable,
    bool? isAnalyticsEnabled,
    String? appVersion,
  }) => SettingsState(
    isDarkMode: isDarkMode ?? this.isDarkMode,
    deviceNotificationGranted:
        deviceNotificationGranted ?? this.deviceNotificationGranted,
    deviceNotificationPermanentlyDenied:
        deviceNotificationPermanentlyDenied ??
        this.deviceNotificationPermanentlyDenied,
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    newsletterSubscribed: newsletterSubscribed ?? this.newsletterSubscribed,
    isLoadingNotificationPrefs:
        isLoadingNotificationPrefs ?? this.isLoadingNotificationPrefs,
    isSavingNotificationPrefs:
        isSavingNotificationPrefs ?? this.isSavingNotificationPrefs,
    notificationPreference:
        notificationPreference ?? this.notificationPreference,
    isLoading: isLoading ?? this.isLoading,
    isWasteCalendarNotificationAvailable:
        isWasteCalendarNotificationAvailable ??
        this.isWasteCalendarNotificationAvailable,
    wasteCalendarNotificationsEnabled:
        wasteCalendarNotificationsEnabled ??
        this.wasteCalendarNotificationsEnabled,
    isLoadingWasteCalendarNotificationPrefs:
        isLoadingWasteCalendarNotificationPrefs ??
        this.isLoadingWasteCalendarNotificationPrefs,
    isSavingWasteCalendarNotificationPrefs:
        isSavingWasteCalendarNotificationPrefs ??
        this.isSavingWasteCalendarNotificationPrefs,
    isAnalyticsAvailable: isAnalyticsAvailable ?? this.isAnalyticsAvailable,
    isAnalyticsEnabled: isAnalyticsEnabled ?? this.isAnalyticsEnabled,
    appVersion: appVersion ?? this.appVersion,
  );
}
