import 'dart:developer' as dev;

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart' show NoParams;
import 'package:permission_handler/permission_handler.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/analytics_config/presentation/analytics_config_provider.dart';
import 'package:template_b/analytics_config/presentation/analytics_consent_provider.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/feat/profile/domain/usecases/get_notification_prefs_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/save_notification_prefs_usecase.dart';
import 'package:template_b/feat/settings/state/settings_state.dart';
import 'package:theme/theme.dart';

final settingsControllerProvider =
    NotifierProvider<SettingsNotifier, SettingsState>(() => SettingsNotifier());

class SettingsNotifier extends Notifier<SettingsState> {
  late GetNotificationPrefsUseCase _getNotificationPrefsUseCase;
  late SaveNotificationPrefsUseCase _saveNotificationPrefsUseCase;

  /// Whether the native OS permission dialog has already been shown once
  /// this session, by a prior [requestOrRedirectToSettings] call here. A single "Don't Allow" only moves `permission_handler`'s status
  /// to `denied`, not `permanentlyDenied` (that needs a second denial on
  /// iOS, and is OEM-dependent on Android) — often it never flips at all on
  /// iOS, since the OS itself has no distinct "permanently denied" concept.
  /// So [SettingsState.deviceNotificationPermanentlyDenied] alone can leave
  /// the Settings toggle calling `Permission.notification.request()` forever
  /// on every tap, which the OS silently no-ops (no dialog, since it already
  /// asked) — this flag lets the toggle route to the app-settings confirm
  /// dialog instead once the OS has had its one shot. Same pattern as
  /// `OnboardingController.askedThisSession`.
  bool _askedThisSession = false;
  bool get askedThisSession => _askedThisSession;

  @override
  SettingsState build() {
    _getNotificationPrefsUseCase = ref.read(
      getNotificationPrefsUseCaseProvider,
    );
    _saveNotificationPrefsUseCase = ref.read(
      saveNotificationPrefsUseCaseProvider,
    );

    final initialTheme = ref.read(themeServiceProvider);
    ref.listen(themeServiceProvider, (_, next) {
      state = state.copyWith(isDarkMode: _isDarkFromMode(next.mode));
    });

    // `analyticsConfigProvider` is a FutureProvider fetched once per
    // session — `watch` here (rather than `read`) so the tile appears the
    // moment the tenant's config resolves, instead of only on next rebuild.
    ref.listen(analyticsConfigProvider, (_, next) {
      state = state.copyWith(
        isAnalyticsAvailable: next.value?.isEnabled ?? false,
      );
    });
    ref.listen(analyticsConsentProvider, (_, next) {
      state = state.copyWith(isAnalyticsEnabled: next == true);
    });

    _loadAppVersion();

    return SettingsState(
      isDarkMode: _isDarkFromMode(initialTheme.mode),
      isAnalyticsAvailable:
          ref.read(analyticsConfigProvider).value?.isEnabled ?? false,
      isAnalyticsEnabled: ref.read(analyticsConsentProvider) == true,
    );
  }

  Future<void> _loadAppVersion() async {
    final version = await AppInfoController.getAppVersion();
    state = state.copyWith(appVersion: version);
  }

  bool _isDarkFromMode(ThemeMode mode) => switch (mode) {
    ThemeMode.dark => true,
    ThemeMode.light => false,
    ThemeMode.system =>
      SchedulerBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark,
  };

  Future<void> toggleDarkMode(bool value) async {
    state = state.copyWith(isDarkMode: value);
    await ref.read(themeServiceProvider.notifier).toggleTheme(value);
  }

  /// Revokes/re-grants analytics consent from the Settings toggle. This
  /// updates the same `analyticsConsentProvider` the initial consent dialog
  /// writes to, so `_matomoAnalyticsServiceProvider` (app_providers.dart)
  /// picks it up immediately and starts/stops sending events accordingly.
  Future<void> toggleAnalytics(bool value) async {
    state = state.copyWith(isAnalyticsEnabled: value);
    await ref.read(analyticsConsentProvider.notifier).setConsent(value);
  }

  // OS-level notification permission (this open-source build ships without
  // Firebase Messaging). Called from refreshDevicePermissionStatus(),
  // recheckDeviceNotificationPermission() and loadNotificationPrefs() below.
  Future<bool> _isDeviceNotificationGranted() async {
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

  Future<void> refreshDevicePermissionStatus() async {
    state = state.copyWith(
      deviceNotificationGranted: await _isDeviceNotificationGranted(),
      deviceNotificationPermanentlyDenied:
          await _isDevicePermissionPermanentlyDenied(),
    );
  }

  Future<void> recheckDeviceNotificationPermission() async {
    final nowGranted = await _isDeviceNotificationGranted();
    final permissionJustGranted =
        !state.deviceNotificationGranted && nowGranted;
    state = state.copyWith(
      deviceNotificationGranted: nowGranted,
      deviceNotificationPermanentlyDenied:
          await _isDevicePermissionPermanentlyDenied(),
      notificationsEnabled: permissionJustGranted
          ? true
          : state.notificationsEnabled,
    );

    if (permissionJustGranted) {
      await saveNotificationPrefs();
    }
  }

  /// Loads the device permission status plus the user's saved backend
  /// preference. Call once when the Settings screen appears.
  Future<void> loadNotificationPrefs() async {
    state = state.copyWith(isLoadingNotificationPrefs: true);

    final deviceGranted = await _isDeviceNotificationGranted();
    final devicePermanentlyDenied =
        await _isDevicePermissionPermanentlyDenied();

    final result = await _getNotificationPrefsUseCase.call(const NoParams());
    result.fold(
      (error) {
        dev.log('[SettingsController] Notification prefs error: $error');
        state = state.copyWith(
          isLoadingNotificationPrefs: false,
          deviceNotificationGranted: deviceGranted,
          deviceNotificationPermanentlyDenied: devicePermanentlyDenied,
        );
      },
      (response) async {
        final prefs = ref.read(preferenceManagerProvider);
        prefs.saveBool(
          StorageKeys.notificationsEnabled,
          response.data?.notificationsEnabled ?? false,
        );
        prefs.saveBool(
          StorageKeys.newsletterEnabled,
          response.data?.newsletterSubscribed ?? false,
        );
        // This open-source build has no waste calendar feature, so its
        // notification toggle is never shown.
        const isWasteCalendarNotificationAvailable = false;
        state = state.copyWith(
          isLoadingNotificationPrefs: false,
          deviceNotificationGranted: deviceGranted,
          deviceNotificationPermanentlyDenied: devicePermanentlyDenied,
          notificationsEnabled: response.data?.notificationsEnabled ?? false,
          newsletterSubscribed: response.data?.newsletterSubscribed ?? false,
          isWasteCalendarNotificationAvailable:
              isWasteCalendarNotificationAvailable,
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Waste calendar notification toggle — not available in this open-source
  // build (no waste calendar feature). Kept as no-ops so the settings screen
  // compiles; the toggle itself is never shown.
  // ---------------------------------------------------------------------------

  Future<void> loadWasteCalendarNotificationPrefs() async {}

  Future<void> saveWasteCalendarNotificationPrefs(bool value) async {}

  /// Persists the push-notification preference to the backend. Called
  /// either directly from the toggle (permission already granted, so this
  /// is a pure preference flip) or after a fresh grant via
  /// [requestOrRedirectToSettings]/[recheckDeviceNotificationPermission].
  Future<void> saveNotificationPrefs({bool? notificationsOverride}) async {
    final previous = state.notificationsEnabled;
    final target = notificationsOverride ?? state.notificationsEnabled;

    state = state.copyWith(
      notificationsEnabled: target,
      isSavingNotificationPrefs: true,
    );

    final result = await _saveNotificationPrefsUseCase.call(
      SaveNotificationPrefsParams(notificationsEnabled: target),
    );
    result.fold(
      (error) {
        dev.log('[SettingsController] Save notification prefs error: $error');
        state = state.copyWith(
          notificationsEnabled: previous,
          isSavingNotificationPrefs: false,
        );
      },
      (_) {
        final prefs = ref.read(preferenceManagerProvider);
        prefs.saveBool(
          StorageKeys.notificationsEnabled,
          state.notificationsEnabled,
        );
        state = state.copyWith(isSavingNotificationPrefs: false);
      },
    );
  }

  // Called from the Settings toggle when device permission isn't granted
  // yet. Only reaches the native prompt when the OS will still show it —
  // the permanently-denied/already-asked-this-session case is handled by
  // the screen's confirm dialog before this is ever called.
  Future<void> requestOrRedirectToSettings() async {
    if (state.deviceNotificationPermanentlyDenied || askedThisSession) {
      await openAppSettings();
      return;
    }
    _askedThisSession = true;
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
}
