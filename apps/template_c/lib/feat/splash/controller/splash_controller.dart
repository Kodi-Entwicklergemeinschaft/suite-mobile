import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:locale/localization_controller.dart';
import 'package:network/network.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_c/core/constant/state_constant.dart';
import 'package:template_c/core/constant/storage_keys.dart';
import 'package:template_c/core/utils/language_code_utils.dart';
import 'package:template_c/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_c/feat/profile/domain/usecases/get_language_preference_usecase.dart';
import 'package:template_c/feat/profile/domain/usecases/update_language_usecase.dart';
import 'package:template_c/feat/splash/state/splash_state.dart';
import 'package:template_c/offline/theme_offline/controller/theme_offline_controller.dart';
import 'package:template_c/theme_config/domain/usecases/get_theme_config_usecase.dart';
import 'package:theme/theme.dart';

final splashControllerProvider =
    NotifierProvider.autoDispose<SplashNotifier, SplashState>(() {
      return SplashNotifier();
    });

class SplashNotifier extends Notifier<SplashState> {
  late GetThemeConfigUseCase _getThemeConfigUseCase;
  late GetLanguagePreferenceUseCase _getLanguagePreferenceUseCase;
  late UpdateLanguageUseCase _updateLanguageUseCase;

  @override
  SplashState build() {
    _getThemeConfigUseCase = ref.read(getThemeConfigUseCaseProvider);
    _getLanguagePreferenceUseCase = ref.read(
      getLanguagePreferenceUseCaseProvider,
    );
    _updateLanguageUseCase = ref.read(updateLanguageUseCaseProvider);
    return const SplashState();
  }

  Future<void> initializeApp() async {
    await _loadThemeConfig();

    if (ref.mounted && !state.hasError) {
      state = state.copyWith(isSuccess: true);
    }
  }

  Future<void> _loadThemeConfig() async {
    final result = await _getThemeConfigUseCase.call(const NoParams());
    result.fold(
      (error) {
        debugPrint('Splash: theme config error: $error');
        state = state.copyWith(stateConstant: StateConstant.error);
      },
      (theme) async {
        ref.read(appThemeNotifierProvider.notifier).setAppTheme(theme);

        // Update Hive cache: remove old theme then store the fresh one
        final themeOffline = ref.read(themeOfflineControllerProvider.notifier);
        await themeOffline.clearCache();
        await themeOffline.cacheTheme(theme);

        state = state.copyWith(stateConstant: StateConstant.success);

        // Kick off language-preference sync if the user is logged in.
        // Runs concurrently — the splash delay gives it time to finish
        // before the app navigates away.
        _initializeLanguagePreference();

        await Future.delayed(const Duration(seconds: 3), () {
          state = state.copyWith(isThemeLoaded: true);
        });
      },
    );
  }

  /// Applies the user's backend-saved language preference at launch, or
  /// seeds the backend with the device's current locale if none is saved
  /// yet. Guests are skipped — `authIsLoggedIn` is only set for real
  /// (non-guest) sessions.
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
            // Bottom nav labels were already fetched using the old locale —
            // refresh them or they'd stay in the wrong language.
            ref
                .read(bottomNavigationControllerProvider.notifier)
                .getBottomConfig();
          }
        } else {
          // New user: no preference yet → persist device lang to backend
          _updateLanguageUseCase.call(UpdateLanguageParams(currentLang));
        }
      },
    );
  }
}
