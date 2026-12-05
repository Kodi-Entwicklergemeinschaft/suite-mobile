import 'dart:async';
import 'dart:developer' as developer;
import 'dart:ui' show Locale;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:locale/localization_controller.dart';
import 'package:network/network.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/core/utils/config_mode.dart';
import 'package:template_b/core/utils/language_code_utils.dart';
import 'package:template_b/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_b/feat/profile/domain/usecases/get_language_preference_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/update_language_usecase.dart';
import 'package:template_b/feat/splash/state/splash_state.dart';
import 'package:template_b/theme_config/domain/usecases/get_theme_config_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/guest_auth_usecase.dart';
import 'package:template_b/feat/auth/data/models/request_model/guest_auth_request_model.dart';
import 'package:template_b/feat/auth/service/auth_service.dart';

import 'package:theme/theme.dart' show appThemeNotifierProvider, AppTheme;
import 'package:template_b/feat/home/controller/home_controller.dart';

/// Provider for splash controller
final splashControllerProvider =
    NotifierProvider.autoDispose<SplashNotifier, SplashState>(() {
      return SplashNotifier();
    });

/// Notifier managing splash screen bootstrap logic
class SplashNotifier extends Notifier<SplashState> {
  late GetThemeConfigUseCase _getThemeConfigUseCase;
  late GuestAuthUseCase _guestAuthUseCase;
  late GetLanguagePreferenceUseCase _getLanguagePreferenceUseCase;
  late UpdateLanguageUseCase _updateLanguageUseCase;

  @override
  SplashState build() {
    // Start loading immediately
    _getThemeConfigUseCase = ref.read(getThemeConfigUseCaseProvider);
    _guestAuthUseCase = ref.read(guestAuthUseCaseProvider);
    _getLanguagePreferenceUseCase = ref.read(
      getLanguagePreferenceUseCaseProvider,
    );
    _updateLanguageUseCase = ref.read(updateLanguageUseCaseProvider);
    return const SplashState();
  }

  /// Initialize app - load config, theme, API calls, etc
  Future<void> initializeApp() async {
    try {
      debugPrint('Splash: Starting app initialization...');

      // Step 1: Load theme config using GetThemeConfigUseCase
      AppTheme? loadedTheme;
      final result = await _getThemeConfigUseCase.call(const NoParams());
      if (!ref.mounted) return;

      result.fold(
        (error) {
          debugPrint('Splash: Error loading theme config: $error');
          throw Exception('Theme config load failed: $error');
        },
        (config) {
          debugPrint('Splash: Theme config loaded');
          loadedTheme = config;
          ref.read(appThemeNotifierProvider.notifier).setAppTheme(config);
          state = state.copyWith(isLoading: false);
          debugPrint('Splash: Theme provider updated');
        },
      );

      // Step 2: Check and authenticate guest
      await _checkAndAuthenticateGuest();
      if (!ref.mounted) return;
      debugPrint('Splash: Guest authentication checked');

      // Language preference is purely cosmetic (a locale switch) and
      // nothing in routing waits on its result — fired in the background
      // instead of being awaited here, so it doesn't hold up splash.
      unawaited(_initializeLanguagePreference());

      // Step 3: Pre-load home config and bottom nav config silently
      if (ref.mounted) {
        await Future.wait([
          // ref.read(homeProvider.notifier).loadConfig(),
          // ref.read(bottomNavigationProvider.notifier).loadConfig(),
        ]);
        debugPrint('Splash: Home and bottom nav config pre-loaded');
      }

      // All operations completed successfully
      debugPrint('Splash: Initialization successful');
      if (!ref.mounted) return;
      state = SplashState(
        isSuccess: true,
        destination: _resolveDestination(loadedTheme),
      );
    } catch (e, stackTrace) {
      debugPrint('Splash: Initialization error: $e');
      debugPrint('Splash: StackTrace: $stackTrace');

      // Set error state - app continues with defaults
      if (ref.mounted) {
        state = SplashState(isSuccess: true, error: 'Failed to initialize: $e');
      }
    } finally {
      // Ensure loading is always false
      if (ref.mounted && state.isLoading) {
        state = state.copyWith(isLoading: false);
      }
    }
  }

  /// Applies the user's backend-saved language preference at launch, or
  /// seeds the backend with the device's current locale if none is saved
  /// yet. Guests are skipped — `authIsLoggedIn` is only ever true for a
  /// real (non-guest) session, since guest login never sets it.
  Future<void> _initializeLanguagePreference() async {
    final prefs = ref.read(preferenceManagerProvider);
    final isLoggedIn = prefs.getBool(StorageKeys.authIsLoggedIn);
    if (!isLoggedIn) return;

    final result = await _getLanguagePreferenceUseCase.call(const NoParams());
    if (!ref.mounted) return;

    result.fold(
      (_) {}, // API failure: silently skip, device lang stays
      (response) {
        final rawPreferred = response.preferredLanguage;
        final preferred = rawPreferred == null
            ? null
            : normalizeLanguageCode(rawPreferred);
        final currentLang = ref
            .read(localizationControllerProvider)
            .languageCode;

        if (preferred != null && preferred.isNotEmpty) {
          if (preferred != currentLang) {
            // Backend preference differs from device lang → apply it
            ref
                .read(localizationControllerProvider.notifier)
                .changeLocale(Locale(preferred));
            // Bottom nav labels were already fetched (concurrently, below)
            // using the old locale — refresh them or they'd stay in the
            // wrong language until the user manually changes it later.
            ref.read(bottomNavigationProvider.notifier).loadConfig();
          }
        } else {
          // New user: no preference yet → persist device lang to backend
          _updateLanguageUseCase.call(UpdateLanguageParams(currentLang));
        }
      },
    );
  }

  /// Onboarding is shown only when the tenant has it enabled via theme config
  /// AND this device hasn't already reached the onboarding flow before.
  String _resolveDestination(AppTheme? theme) {
    final prefs = ref.read(preferenceManagerProvider);
    final alreadyCompleted = prefs.getBool(StorageKeys.onboardingCompleted);
    if (alreadyCompleted) return SplashDestination.bottomNavigation;

    if (theme?.onboardingEnabled == true) {
      return SplashDestination.onboarding;
    }
    return SplashDestination.bottomNavigation;
  }

  Future<void> _checkAndAuthenticateGuest() async {
    // Offline/demo mode (no real BASE_URL): there is no backend to issue a
    // guest token, so skip guest auth and run from the bundled config.
    if (!isLiveMode) {
      developer.log(
        'No BASE_URL configured, skipping guest auth (offline/config mode)',
        name: 'SplashController._checkAndAuthenticateGuest',
      );
      return;
    }
    try {
      final prefs = ref.read(preferenceManagerProvider);
      final securePrefs = ref.read(securePreferencesProvider);

      final isAuthenticated = prefs.getBool(StorageKeys.authIsLoggedIn);
      final accessToken = await securePrefs.getString(
        StorageKeys.authAccessToken,
      );
      final hasAccessToken = accessToken != null && accessToken.isNotEmpty;

      developer.log(
        'Auth check: isAuthenticated=$isAuthenticated, hasAccessToken=$hasAccessToken',
        name: 'SplashController._checkAndAuthenticateGuest',
      );

      if (hasAccessToken) {
        developer.log(
          'Token already exists (guest or real), skipping guest auth',
          name: 'SplashController._checkAndAuthenticateGuest',
        );
        return;
      }

      var deviceId = prefs.getStringOrNull(StorageKeys.deviceId);

      if (deviceId == null || deviceId.isEmpty) {
        deviceId = await DeviceInfoController.getDeviceUUID();

        if (deviceId == null || deviceId.isEmpty) {
          developer.log(
            'No device ID found, skipping guest auth',
            name: 'SplashController._checkAndAuthenticateGuest',
          );
          return;
        }

        await prefs.saveString(StorageKeys.deviceId, deviceId);
        developer.log(
          'Device ID generated and stored: $deviceId',
          name: 'SplashController._checkAndAuthenticateGuest',
        );
      } else {
        developer.log(
          'Using stored device ID: $deviceId',
          name: 'SplashController._checkAndAuthenticateGuest',
        );
      }

      developer.log(
        'Authenticating as guest with deviceId=$deviceId',
        name: 'SplashController._checkAndAuthenticateGuest',
      );

      final guestAuthRequest = GuestAuthRequestModel(deviceId: deviceId);
      final result = await _guestAuthUseCase.call(guestAuthRequest);

      await result.fold(
        (error) async {
          developer.log(
            'Guest auth error: $error',
            name: 'SplashController._checkAndAuthenticateGuest',
            error: error,
          );
          // Continue app without guest login
        },
        (guestResponse) async {
          developer.log(
            'Guest authenticated: guestUserId=${guestResponse.id}, role=${guestResponse.role}',
            name: 'SplashController._checkAndAuthenticateGuest',
          );
          // Save guest tokens so interceptor can attach Authorization header
          if (guestResponse.accessToken != null &&
              guestResponse.accessToken!.isNotEmpty) {
            final authService = ref.read(authServiceProvider);
            await authService.saveTokens(
              accessToken: guestResponse.accessToken!,
              refreshToken: guestResponse.refreshToken ?? '',
              expiresIn: guestResponse.expiresIn ?? 3600,
              role: guestResponse.role,
              isGuest: true,
            );
            developer.log(
              'Guest tokens saved successfully',
              name: 'SplashController._checkAndAuthenticateGuest',
            );
          }
        },
      );
    } catch (e, stackTrace) {
      developer.log(
        'Error during guest authentication: $e',
        name: 'SplashController._checkAndAuthenticateGuest',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }
}
