import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/storage_keys.dart';

/// The user's current analytics consent decision.
///
/// `null` means the consent prompt has never been answered — the dialog
/// must be shown. Once set to `true`/`false` via the initial prompt, it can
/// still be revoked/re-granted later from the Settings screen's analytics
/// toggle — see `SettingsScreen`.
final analyticsConsentProvider =
    NotifierProvider<AnalyticsConsentNotifier, bool?>(
      AnalyticsConsentNotifier.new,
    );

class AnalyticsConsentNotifier extends Notifier<bool?> {
  @override
  bool? build() {
    final preferences = ref.read(preferenceManagerProvider);
    final decided = preferences.getBool(StorageKeys.analyticsConsentDecided);
    if (!decided) return null;
    return preferences.getBool(StorageKeys.analyticsConsentGranted);
  }

  Future<void> setConsent(bool granted) async {
    final preferences = ref.read(preferenceManagerProvider);
    await preferences.saveBool(StorageKeys.analyticsConsentDecided, true);
    await preferences.saveBool(StorageKeys.analyticsConsentGranted, granted);
    state = granted;
  }
}
