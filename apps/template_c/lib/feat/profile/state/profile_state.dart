import 'package:template_c/core/constant/common_enums.dart';
import 'package:template_c/feat/profile/data/models/profile_model.dart';
import 'package:template_c/feat/profile/data/models/profile_page_config_model.dart';

class ProfileState {
  final StateEnum state;
  final String? message;
  final ProfileModel? data;
  final bool isGuestUser;

  /// Whether the OS currently grants the notification permission.
  final bool deviceNotificationGranted;

  /// Whether the OS will no longer show its own permission dialog — the
  /// user must be routed to system Settings to change it. `permission_handler`
  /// is the only source that distinguishes this from a plain "denied"
  /// (never asked / can still prompt again).
  final bool deviceNotificationPermanentlyDenied;

  /// The user's saved backend preference for push notifications — what the
  /// toggle actually reflects, distinct from [deviceNotificationGranted]
  /// (the OS-level permission).
  final bool notificationsEnabled;
  final bool isLoadingNotificationPrefs;
  final String version;
  final List<ProfilePageItemModel> profilePageItems;

  // ─── Language ─────────────────────────────────────────────────────────────

  /// Languages enabled for this city, normalised to ISO 639-1 codes.
  final List<String> enabledLanguages;

  /// Default language for this city (normalised).
  final String? defaultLanguage;

  /// The user's stored backend language preference (normalised).
  final String? preferredLanguage;

  /// True while getCityLanguages API is in flight.
  final bool isLoadingLanguages;

  /// True while updateLanguage API is in flight.
  final bool isChangingLanguage;

  const ProfileState({
    this.state = StateEnum.initial,
    this.message,
    this.data,
    this.isGuestUser = false,
    this.deviceNotificationGranted = false,
    this.deviceNotificationPermanentlyDenied = false,
    this.notificationsEnabled = false,
    this.isLoadingNotificationPrefs = false,
    this.version = '',
    this.enabledLanguages = const [],
    this.defaultLanguage,
    this.preferredLanguage,
    this.isLoadingLanguages = false,
    this.isChangingLanguage = false,
    this.profilePageItems = const [],
  });

  ProfileState copyWith({
    StateEnum? state,
    String? message,
    ProfileModel? data,
    bool? isGuestUser,
    bool? deviceNotificationGranted,
    bool? deviceNotificationPermanentlyDenied,
    bool? notificationsEnabled,
    bool? isLoadingNotificationPrefs,
    String? version,
    List<String>? enabledLanguages,
    String? defaultLanguage,
    String? preferredLanguage,
    bool? isLoadingLanguages,
    bool? isChangingLanguage,
    List<ProfilePageItemModel>? profilePageItems,
  }) {
    return ProfileState(
      state: state ?? this.state,
      message: message ?? this.message,
      data: data ?? this.data,
      isGuestUser: isGuestUser ?? this.isGuestUser,
      deviceNotificationGranted:
          deviceNotificationGranted ?? this.deviceNotificationGranted,
      deviceNotificationPermanentlyDenied:
          deviceNotificationPermanentlyDenied ??
          this.deviceNotificationPermanentlyDenied,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      isLoadingNotificationPrefs:
          isLoadingNotificationPrefs ?? this.isLoadingNotificationPrefs,
      version: version ?? this.version,
      enabledLanguages: enabledLanguages ?? this.enabledLanguages,
      defaultLanguage: defaultLanguage ?? this.defaultLanguage,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      isLoadingLanguages: isLoadingLanguages ?? this.isLoadingLanguages,
      isChangingLanguage: isChangingLanguage ?? this.isChangingLanguage,
      profilePageItems: profilePageItems ?? this.profilePageItems,
    );
  }
}
