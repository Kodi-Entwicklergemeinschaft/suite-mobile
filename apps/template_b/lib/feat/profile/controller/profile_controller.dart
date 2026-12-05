import 'dart:developer' as developer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:flutter/material.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/core/utils/language_code_utils.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';
import 'package:template_b/feat/profile/domain/usecases/get_profile_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_profile_page_config_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_city_languages_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_language_preference_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/update_language_usecase.dart';
import 'package:template_b/feat/profile/data/repositories/profile_repository_impl.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/auth/domain/usecases/logout_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/guest_auth_usecase.dart';
import 'package:template_b/feat/auth/data/models/request_model/guest_auth_request_model.dart';
import 'package:template_b/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:common_components/common_components.dart';

/// Provider for profile controller
final profileControllerProvider =
    NotifierProvider.autoDispose<ProfileNotifier, ProfileState>(
      () => ProfileNotifier(),
    );

/// Notifier managing profile logic
class ProfileNotifier extends Notifier<ProfileState> {
  late GetProfileUseCase _getProfileUseCase;
  late LogoutUseCase _logoutUseCase;
  late GetProfilePageConfigUseCase _getProfilePageConfigUseCase;
  late GetCityLanguagesUseCase _getCityLanguagesUseCase;
  late GetLanguagePreferenceUseCase _getLanguagePreferenceUseCase;
  late UpdateLanguageUseCase _updateLanguageUseCase;

  @override
  ProfileState build() {
    _getProfileUseCase = ref.read(getProfileUseCaseProvider);
    _logoutUseCase = ref.read(logoutUseCaseProvider);
    _getProfilePageConfigUseCase = ref.read(
      getProfilePageConfigUseCaseProvider,
    );
    _getCityLanguagesUseCase = ref.read(getCityLanguagesUseCaseProvider);
    _getLanguagePreferenceUseCase = ref.read(
      getLanguagePreferenceUseCaseProvider,
    );
    _updateLanguageUseCase = ref.read(updateLanguageUseCaseProvider);
    Future.microtask(() {
      getProfile();
    });
    Future.microtask(() => getProfilePageConfig());
    return ProfileState();
  }

  /// Fetch current user profile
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
    state = state.copyWith(state: StateEnum.success, data: profile);
  }

  /// Fetch config-driven action items shown below Settings on the profile
  /// page (e.g. Wishlist). Fetched regardless of login state; each item is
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

  /// Fetch languages enabled for the user's city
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
        state = state.copyWith(
          isLoadingLanguages: false,
          state: StateEnum.errorSnackBar,
          message: error.toString(),
        );
      },
      (response) {
        final defaultLanguage = response.defaultLanguage;
        state = state.copyWith(
          isLoadingLanguages: false,
          // toSet() so a backend list containing both 'dk' and 'da' doesn't
          // render Danish twice after normalization.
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

  /// Fetch the user's persisted language preference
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

  /// Persist the user's language preference. `preferredLanguage` is set
  /// optimistically (before the request resolves) so the selection screen,
  /// which reads it directly rather than mirroring it into local state, can
  /// reflect the tap immediately.
  Future<void> updateLanguage(String language) async {
    state = state.copyWith(
      preferredLanguage: language,
      isChangingLanguage: true,
    );

    final result = await _updateLanguageUseCase.call(
      UpdateLanguageParams(language),
    );
    await result.fold(
      (error) async {
        developer.log(
          'Update Language Error: $error',
          name: 'ProfileController.updateLanguage',
          error: error,
        );
        state = state.copyWith(
          state: StateEnum.errorSnackBar,
          message: error.toString(),
          isChangingLanguage: false,
        );
      },
      (_) async {
        // Some profile fields (e.g. displayName) are computed/localized
        // server-side, so refetch to keep them current under the new
        // Accept-Language rather than only patching preferredLanguage.
        await getProfile();
        state = state.copyWith(isChangingLanguage: false);
      },
    );
  }

  /// Refresh profile data
  Future<void> refreshProfile() => getProfile();

  /// Logout user
  Future<void> logout() async {
    state = state.copyWith(state: StateEnum.loadingDialog);

    developer.log('Logout Request', name: 'ProfileController.logout');

    final result = await _logoutUseCase.call(const NoParams());

    result.fold(
      (error) {
        developer.log(
          'Logout Error: $error',
          name: 'ProfileController.logout',
          error: error,
        );
        state = state.copyWith(
          state: StateEnum.errorSnackBar,
          message: error.toString(),
        );
      },
      (_) {
        developer.log('Logout Success', name: 'ProfileController.logout');
        // Update auth state
        ref.read(authStateProvider.notifier).setLoggedOut();
        // Tracked once here, not in `LogoutListener` — that widget is
        // mounted on every bottom-nav tab simultaneously (kept alive by
        // `IndexedStack`), so listening for this state change at the
        // widget layer fired the event once per mounted listener (4x) for
        // a single logout. This provider-level state transition happens
        // exactly once per logout call, so tracking it here is correct.
        ref
            .read(analyticsServiceProvider)
            .logEvent(
              AnalyticsEvent(
                category: 'auth',
                action: 'signout_success',
                name: 'common_methods',
              ),
            );
        state = state.copyWith(state: StateEnum.success, profilePageItems: []);
        // Re-obtain a guest token so protected endpoints remain accessible
        // without requiring the user to restart the app.
        _reAuthenticateAsGuest();
      },
    );
  }

  Future<void> _reAuthenticateAsGuest() async {
    try {
      final prefs = ref.read(preferenceManagerProvider);
      final deviceId = prefs.getStringOrNull(StorageKeys.deviceId);
      if (deviceId == null || deviceId.isEmpty) return;
      await ref
          .read(guestAuthUseCaseProvider)
          .call(GuestAuthRequestModel(deviceId: deviceId));
      developer.log(
        'Guest re-auth after logout successful',
        name: 'ProfileController._reAuthenticateAsGuest',
      );
      await ref.read(bottomNavigationProvider.notifier).loadConfig();
    } catch (e) {
      developer.log(
        'Guest re-auth after logout failed: $e',
        name: 'ProfileController._reAuthenticateAsGuest',
      );
    }
  }
}
