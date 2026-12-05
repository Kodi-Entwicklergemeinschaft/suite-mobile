import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:template_b/feat/settings/controller/settings_controller.dart';
import 'package:template_b/feat/settings/presentation/settings_screen.dart';
import 'package:template_b/feat/settings/state/settings_state.dart';
import 'package:theme/theme.dart';

import '../../../helpers/profile_ui_harness.dart';
import '../../../helpers/screen_harness.dart';

class _Settings extends SettingsNotifier {
  _Settings(this.initial);
  final SettingsState initial;
  final log = <String>[];

  @override
  SettingsState build() => initial;

  @override
  Future<void> loadNotificationPrefs() async => log.add('load');

  @override
  Future<void> refreshDevicePermissionStatus() async => log.add('refresh');

  @override
  Future<void> recheckDeviceNotificationPermission() async =>
      log.add('recheck');

  @override
  Future<void> toggleDarkMode(bool value) async {
    log.add('dark:$value');
    state = state.copyWith(isDarkMode: value);
  }

  @override
  Future<void> toggleAnalytics(bool value) async {
    log.add('analytics:$value');
    state = state.copyWith(isAnalyticsEnabled: value);
  }

  @override
  Future<void> saveWasteCalendarNotificationPrefs(bool value) async =>
      log.add('waste:$value');
}

AppTheme _theme({bool language = true}) => AppTheme(
  colors: AppColors.defaultColors,
  font: const AppFont(fontFamily: 'Roboto'),
  enableLanguageChange: language,
);

void main() {
  setUpAll(initScreenHarness);

  late RecordingAnalytics analytics;

  Future<(GoRouter, _Settings)> pump(
    WidgetTester t,
    SettingsState state, {
    bool loggedIn = false,
    bool language = true,
    bool showProfileSettings = true,
  }) async {
    analytics = RecordingAnalytics();
    final fake = _Settings(state);
    final router = await t.pumpNamedScreen(
      SettingsScreen(showProfileSettings: showProfileSettings),
      overrides: [
        ...await profileUiOverrides(loggedIn: loggedIn, analytics: analytics),
        settingsControllerProvider.overrideWith(() => fake),
        appThemeProvider.overrideWithValue(_theme(language: language)),
      ],
      stubNames: ['change_language', 'legal', 'profile_settings'],
    );
    await t.pump();
    return (router, fake);
  }

  testWidgets('loads notification prefs after the first frame', (t) async {
    final (_, fake) = await pump(t, SettingsState());
    expect(fake.log, contains('load'));
  });

  testWidgets('language tile navigates and tracks', (t) async {
    final (router, _) = await pump(t, SettingsState());
    await t.tap(find.text('change_language'));
    await t.pumpAndSettle();
    expect(router.currentLocation, '/change_language');
    expect(analytics.sawAction('language_open_click'), isTrue);
  });

  testWidgets('language tile hidden when the tenant disables it', (t) async {
    await pump(t, SettingsState(), language: false);
    expect(find.text('change_language'), findsNothing);
  });

  testWidgets('legal tile navigates', (t) async {
    final (router, _) = await pump(t, SettingsState());
    await t.tap(find.text('legal'));
    await t.pumpAndSettle();
    expect(router.currentLocation, '/legal');
  });

  testWidgets('profile settings tile navigates when logged in', (t) async {
    final (router, _) = await pump(t, SettingsState(), loggedIn: true);
    await t.tap(find.text('profile_settings'));
    await t.pumpAndSettle();
    expect(router.currentLocation, '/profile_settings');
    expect(analytics.sawAction('profile_settings_open_click'), isTrue);
  });

  testWidgets('profile settings tile hidden when disabled by caller', (
    t,
  ) async {
    await pump(t, SettingsState(), loggedIn: true, showProfileSettings: false);
    expect(find.text('profile_settings'), findsNothing);
  });

  testWidgets('dark mode toggle tracks the event', (t) async {
    final (_, fake) = await pump(t, SettingsState(isDarkMode: false));
    await t.tap(find.byType(CommonSwitchToggle).first);
    await t.pump();
    expect(fake.log, contains('dark:true'));
    expect(analytics.sawAction('dark_mode_toggle'), isTrue);
  });

  testWidgets('analytics switch off then on logs and toggles', (t) async {
    final (_, fake) = await pump(
      t,
      SettingsState(isAnalyticsAvailable: true, isAnalyticsEnabled: true),
    );
    await t.tap(find.byType(CommonSwitchToggle).last);
    await t.pump();
    expect(fake.log, contains('analytics:false'));
    expect(
      analytics.events.where((e) => e.action == 'analytics_tracking_toggle'),
      hasLength(1),
    );
    expect(analytics.events.last.name, 'disabled');
    await t.tap(find.byType(CommonSwitchToggle).last);
    await t.pump();
    expect(fake.log, contains('analytics:true'));
    expect(analytics.events.last.name, 'enabled');
  });

  testWidgets('waste calendar toggle is inert while notifications are off', (
    t,
  ) async {
    final (_, fake) = await pump(
      t,
      SettingsState(
        isWasteCalendarNotificationAvailable: true,
        wasteCalendarNotificationsEnabled: true,
      ),
    );
    final ignore = t.widget<IgnorePointer>(
      find
          .ancestor(
            of: find.byType(CommonSwitchToggle).at(0),
            matching: find.byType(IgnorePointer),
          )
          .first,
    );
    expect(ignore.ignoring, isTrue);
    await t.tap(find.byType(CommonSwitchToggle).first, warnIfMissed: false);
    await t.pump();
    expect(fake.log.where((e) => e.startsWith('waste')), isEmpty);
  });

  testWidgets('waste calendar row shows a spinner while saving', (t) async {
    await pump(
      t,
      SettingsState(
        isWasteCalendarNotificationAvailable: true,
        isSavingWasteCalendarNotificationPrefs: true,
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('spinner only while waste calendar prefs load', (t) async {
    await pump(t, SettingsState(isLoadingWasteCalendarNotificationPrefs: true));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('dark_mode'), findsNothing);
  });

  testWidgets('app resume re-syncs the device permission', (t) async {
    final (_, fake) = await pump(t, SettingsState());
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(fake.log, contains('refresh'));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump();
    expect(fake.log.where((e) => e == 'refresh'), hasLength(1));
  });

  testWidgets('back button pops back', (t) async {
    final (router, _) = await pump(t, SettingsState());
    await t.tap(find.text('legal'));
    await t.pumpAndSettle();
    router.pop();
    await t.pumpAndSettle();
    expect(router.currentLocation, '/');
    expect(find.text('dark_mode'), findsOneWidget);
  });

  testWidgets('dark theme renders', (t) async {
    analytics = RecordingAnalytics();
    await t.pumpNamedScreen(
      const SettingsScreen(),
      brightness: Brightness.dark,
      overrides: [
        ...await profileUiOverrides(analytics: analytics),
        settingsControllerProvider.overrideWith(
          () => _Settings(SettingsState(appVersion: '2.0')),
        ),
      ],
    );
    expect(find.text('2.0'), findsOneWidget);
  });
}
