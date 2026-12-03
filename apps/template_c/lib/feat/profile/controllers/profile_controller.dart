import 'dart:developer' as developer;
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_c/core/constant/common_enums.dart';
import 'package:template_c/core/feature_flags.dart';
import 'package:template_c/core/utils/language_code_utils.dart';
import 'package:template_c/feat/auth/domain/usecases/logout_usecase.dart';
import 'package:template_c/feat/profile/data/models/profile_model.dart';
import 'package:template_c/feat/profile/domain/usecases/get_city_languages_usecase.dart';
import 'package:template_c/feat/profile/domain/usecases/get_language_preference_usecase.dart';
import 'package:template_c/feat/profile/domain/usecases/get_profile_usecase.dart';
import 'package:template_c/feat/profile/domain/usecases/get_notification_prefs_usecase.dart';
import 'package:template_c/feat/profile/domain/usecases/save_notification_prefs_usecase.dart';
import 'package:template_c/feat/profile/domain/usecases/update_language_usecase.dart';
import 'package:template_c/feat/profile/domain/usecases/get_profile_page_config_usecase.dart';
import 'package:template_c/feat/profile/state/profile_state.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../core/constant/storage_keys.dart';

final profileControllerProvider =
    NotifierProvider.autoDispose<ProfileController, ProfileState>(
      () => ProfileController(),
    );

class ProfileController extends Notifier<ProfileState> {
  late LogoutUseCase _logoutUseCase;
  late AppPreferenceManager _preferences;
  late GetProfileUseCase _getProfileUseCase;
  late GetNotificationPrefsUseCase _getNotificationPrefsUseCase;
  late SaveNotificationPrefsUseCase _saveNotificationPrefsUseCase;
  late GetCityLanguagesUseCase _getCityLanguagesUseCase;
  late GetLanguagePreferenceUseCase _getLanguagePreferenceUseCase;
  late UpdateLanguageUseCase _updateLanguageUseCase;
  late GetProfilePageConfigUseCase _getProfilePageConfigUseCase;

  @override
  ProfileState build() {
    _logoutUseCase = ref.read(logoutUseCaseProvider);
    _preferences = ref.read(preferenceManagerProvider);
    _getProfileUseCase = ref.read(getProfileUseCaseProvider);
    _getNotificationPrefsUseCase = ref.read(
      getNotificationPrefsUseCaseProvider,
    );
    _saveNotificationPrefsUseCase = ref.read(
      saveNotificationPrefsUseCaseProvider,
    );
    _getCityLanguagesUseCase = ref.read(getCityLanguagesUseCaseProvider);
    _getLanguagePreferenceUseCase = ref.read(
      getLanguagePreferenceUseCaseProvider,
    );
    _updateLanguageUseCase = ref.read(updateLanguageUseCaseProvider);
    _getProfilePageConfigUseCase = ref.read(
      getProfilePageConfigUseCaseProvider,
    );

    Future.microtask(() {
      getProfile();
      loadUserType();
      loadNotificationStatus();
      getProfilePageConfig();
    });
    return const ProfileState();
  }

  /// Fetch config-driven action items shown below Settings on the profile
  /// page (e.g. Favourites). Fetched regardless of login state; each item is
  /// filtered for display based on its own `action.config.requireLogin`.
  Future<void> getProfilePageConfig() async {
    final result = await _getProfilePageConfigUseCase.call(NoParams());
    result.fold(
      (error) {
        developer.log(
          'Get Profile Page Config Error: $error',
          name: 'ProfileController.getProfilePageConfig',
          error: error,
        );
      },
      (config) {
        state = state.copyWith(profilePageItems: config.items ?? []);
      },
    );
  }

  void loadUserType() async {
    final userType = _preferences.getStringOrEmpty(StorageKeys.authRole);
    final isGuestUser = userType.isNotEmpty && userType == UserRole.guest.value;
    state = state.copyWith(isGuestUser: isGuestUser);
  }

  /// Loads the device permission status plus the user's saved backend
  /// preference. Called once at build() and again on every app resume (see
  /// ProfileBottomSheet.didChangeAppLifecycleState).
  Future<void> loadNotificationStatus() async {
    if (!isNotificationEnabled) return;
    state = state.copyWith(isLoadingNotificationPrefs: true);

    final deviceGranted = await _isDeviceNotificationGranted();
    final devicePermanentlyDenied =
        await _isDevicePermissionPermanentlyDenied();

    final result = await _getNotificationPrefsUseCase.call(const NoParams());
    result.fold(
      (error) {
        state = state.copyWith(
          isLoadingNotificationPrefs: false,
          deviceNotificationGranted: deviceGranted,
          deviceNotificationPermanentlyDenied: devicePermanentlyDenied,
        );
      },
      (response) {
        state = state.copyWith(
          isLoadingNotificationPrefs: false,
          deviceNotificationGranted: deviceGranted,
          deviceNotificationPermanentlyDenied: devicePermanentlyDenied,
          notificationsEnabled: response.data?.notificationsEnabled ?? false,
        );
      },
    );
  }

  /// Persists the push-notification preference to the backend. Called
  /// either directly from the toggle (permission already granted, so this
  /// is a pure preference flip) or after a fresh grant via
  /// [requestOrRedirectToSettings].
  Future<void> saveNotificationPrefs({bool? notificationsOverride}) async {
    final previous = state.notificationsEnabled;
    final target = notificationsOverride ?? state.notificationsEnabled;

    state = state.copyWith(notificationsEnabled: target);

    final result = await _saveNotificationPrefsUseCase.call(
      SaveNotificationPrefsParams(notificationsEnabled: target),
    );
    result.fold((error) {
      state = state.copyWith(notificationsEnabled: previous);
    }, (_) {});
  }

  Future<bool> _isDeviceNotificationGranted() async {
    // OS-level permission status (this open-source build ships without
    // Firebase Messaging).
    final status = await Permission.notification.status;
    return status.isGranted || status.isProvisional;
  }

  // `permission_handler`'s status is the only
  // source that distinguishes "never asked / can still show the native OS
  // dialog" (denied) from "user blocked it in system Settings"
  // (permanentlyDenied/restricted) — needed so the UI only routes to
  // app-settings when the native dialog genuinely won't appear again.
  Future<bool> _isDevicePermissionPermanentlyDenied() async {
    final status = await Permission.notification.status;
    return status.isPermanentlyDenied || status.isRestricted;
  }

  // Called from the profile sheet's notifications toggle. There's no in-app
  // way to revoke a granted OS permission, so once it's granted (or the OS
  // won't show its dialog again) the only path is system Settings;
  // otherwise trigger the native prompt directly.
  // Called from the notifications toggle when device permission isn't
  // granted yet. Only reaches the native prompt when the OS will still show
  // it — the permanently-denied case is handled by the caller's confirm
  // dialog before this is ever called.
  Future<void> requestOrRedirectToSettings() async {
    if (state.deviceNotificationPermanentlyDenied) {
      await openAppSettings();
      return;
    }
    final status = await Permission.notification.request();
    final granted = status.isGranted || status.isProvisional;
    state = state.copyWith(
      deviceNotificationGranted: granted,
      deviceNotificationPermanentlyDenied:
          status.isPermanentlyDenied || status.isRestricted,
      notificationsEnabled: granted ? true : state.notificationsEnabled,
    );
    if (granted) {
      await saveNotificationPrefs();
    }
  }

  Future<void> logout() async {
    state = state.copyWith(state: StateEnum.loading);
    await _logoutUseCase.call(NoParams());
    state = state.copyWith(state: StateEnum.unauthorize);
  }

  Future<void> getProfile() async {
    state = state.copyWith(state: StateEnum.loading);

    final result = await _getProfileUseCase.call(NoParams());
    result.fold(
      (error) {
        developer.log(
          'Get Profile Error: $error',
          name: 'ProfileController.getProfile',
          error: error,
        );
        state = state.copyWith(
          state: StateEnum.error,
          message: error.toString(),
        );
      },
      (profile) {
        developer.log(
          'Get Profile Success',
          name: 'ProfileController.getProfile',
        );
        state = state.copyWith(state: StateEnum.success, data: profile);
      },
    );
  }

  void setProfileData(ProfileModel profile) {
    final existing = state.data;
    final merged = (existing != null)
        ? profile.copyWith(
            events: profile.events ?? existing.events,
            organizer: profile.organizer ?? existing.organizer,
          )
        : profile;
    state = state.copyWith(state: StateEnum.success, data: merged);
  }

  void getVersionName() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();

      state = state.copyWith(version: packageInfo.version);
    } catch (error) {
      debugPrint('error while getting version name: $error');
    }
  }

  // ─── Language ─────────────────────────────────────────────────────────────

  /// Fetch languages enabled for the user's city.
  Future<void> loadCityLanguages() async {
    state = state.copyWith(isLoadingLanguages: true);
    final result = await _getCityLanguagesUseCase.call(const NoParams());
    result.fold(
      (error) {
        developer.log(
          'City Languages Error: $error',
          name: 'ProfileController.loadCityLanguages',
          error: error,
        );
        state = state.copyWith(isLoadingLanguages: false);
      },
      (response) {
        final defaultLanguage = response.defaultLanguage;
        state = state.copyWith(
          isLoadingLanguages: false,
          // toSet() so a backend list containing both 'dk' and 'da' doesn't
          // render Danish twice after normalisation.
          enabledLanguages: response.enabledLanguages
              .map(normalizeLanguageCode)
              .toSet()
              .toList(),
          defaultLanguage: defaultLanguage == null
              ? null
              : normalizeLanguageCode(defaultLanguage),
        );
      },
    );
  }

  /// Fetch the user's persisted language preference.
  Future<void> loadLanguagePreference() async {
    final result = await _getLanguagePreferenceUseCase.call(const NoParams());
    result.fold(
      (error) {
        developer.log(
          'Language Preference Error: $error',
          name: 'ProfileController.loadLanguagePreference',
          error: error,
        );
      },
      (response) {
        final lang = response.preferredLanguage;
        if (lang != null && lang.isNotEmpty) {
          state = state.copyWith(
            preferredLanguage: normalizeLanguageCode(lang),
          );
        }
      },
    );
  }

  /// Persist the user's language preference. [preferredLanguage] is set
  /// optimistically before the request so the UI updates immediately.
  Future<void> updateLanguage(String language) async {
    state = state.copyWith(
      preferredLanguage: language,
      isChangingLanguage: true,
    );
    final result = await _updateLanguageUseCase.call(
      UpdateLanguageParams(language),
    );
    result.fold(
      (error) {
        developer.log(
          'Update Language Error: $error',
          name: 'ProfileController.updateLanguage',
          error: error,
        );
        state = state.copyWith(
          isChangingLanguage: false,
          state: StateEnum.errorSnackBar,
          message: error.toString(),
        );
      },
      (_) {
        state = state.copyWith(isChangingLanguage: false);
      },
    );
  }
}
