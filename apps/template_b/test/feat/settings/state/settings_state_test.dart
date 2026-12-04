import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/settings/state/settings_state.dart';

void main() {
  test('defaults', () {
    final s = SettingsState();
    expect(s.isDarkMode, true);
    expect(s.deviceNotificationGranted, false);
    expect(s.notificationsEnabled, false);
    expect(s.isAnalyticsAvailable, false);
    expect(s.appVersion, isNull);
    expect(s.isLoadingNotificationPrefs, false);
  });

  test('copyWith overrides only provided fields', () {
    final s = SettingsState(notificationsEnabled: true, appVersion: '1.0');
    final c = s.copyWith(isDarkMode: false, isAnalyticsEnabled: true);
    expect(c.isDarkMode, false);
    expect(c.isAnalyticsEnabled, true);
    expect(c.notificationsEnabled, true);
    expect(c.appVersion, '1.0');
  });

  test('copyWith can set every flag', () {
    final c = SettingsState().copyWith(
      deviceNotificationGranted: true,
      deviceNotificationPermanentlyDenied: true,
      newsletterSubscribed: true,
      isLoadingNotificationPrefs: true,
      isSavingNotificationPrefs: true,
      notificationPreference: 'x',
      isLoading: true,
      isWasteCalendarNotificationAvailable: true,
      wasteCalendarNotificationsEnabled: true,
      isLoadingWasteCalendarNotificationPrefs: true,
      isSavingWasteCalendarNotificationPrefs: true,
      isAnalyticsAvailable: true,
    );
    expect(c.deviceNotificationGranted, true);
    expect(c.deviceNotificationPermanentlyDenied, true);
    expect(c.newsletterSubscribed, true);
    expect(c.isLoadingNotificationPrefs, true);
    expect(c.isSavingNotificationPrefs, true);
    expect(c.notificationPreference, 'x');
    expect(c.isLoading, true);
    expect(c.isWasteCalendarNotificationAvailable, true);
    expect(c.wasteCalendarNotificationsEnabled, true);
    expect(c.isLoadingWasteCalendarNotificationPrefs, true);
    expect(c.isSavingWasteCalendarNotificationPrefs, true);
    expect(c.isAnalyticsAvailable, true);
  });
}
