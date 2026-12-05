import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/feat/settings/controller/settings_controller.dart';
import 'package:template_b/feat/settings/presentation/settings_screen.dart';
import 'package:template_b/feat/settings/state/settings_state.dart';
import 'package:network/network.dart';

import '../../../helpers/mocks.dart';
import '../../../helpers/profile_l10n.dart';
import '../../../helpers/profile_prefs.dart';

/// Skips the platform-bound notification permission loading that the real
/// notifier performs when the screen opens.
class _FakeSettingsNotifier extends SettingsNotifier {
  _FakeSettingsNotifier(this.initial);
  final SettingsState initial;
  bool? lastDarkMode;
  bool? lastAnalytics;

  @override
  SettingsState build() => initial;

  @override
  Future<void> loadNotificationPrefs() async {}

  @override
  Future<void> toggleDarkMode(bool value) async {
    lastDarkMode = value;
    state = state.copyWith(isDarkMode: value);
  }

  @override
  Future<void> toggleAnalytics(bool value) async {
    lastAnalytics = value;
    state = state.copyWith(isAnalyticsEnabled: value);
  }
}

void main() {
  late MockAnalyticsService analytics;
  late AppPreferenceManager prefs;

  setUp(() async {
    analytics = MockAnalyticsService();
    when(() => analytics.logScreenView(any())).thenAnswer((_) async {});
    when(() => analytics.logScreenEnd(any())).thenAnswer((_) async {});
    when(() => analytics.logEvent(any())).thenAnswer((_) async {});
    prefs = await makeFakePrefs({StorageKeys.authIsLoggedIn: false});
  });

  setUpAll(() {
    registerFallbackValue(
      AnalyticsEvent(category: 'c', action: 'a', name: 'n'),
    );
  });

  Future<_FakeSettingsNotifier> pump(
    WidgetTester tester,
    SettingsState state, {
    bool loggedIn = false,
  }) async {
    prefs = await makeFakePrefs({StorageKeys.authIsLoggedIn: loggedIn});
    final fake = _FakeSettingsNotifier(state);
    await tester.pumpAppL10n(
      const SettingsScreen(),
      overrides: [
        settingsControllerProvider.overrideWith(() => fake),
        analyticsServiceProvider.overrideWithValue(analytics),
        preferenceManagerProvider.overrideWithValue(prefs),
        apiHelperProvider.overrideWithValue(MockApiHelper()),
      ],
    );
    await tester.pump();
    return fake;
  }

  testWidgets('renders base tiles and app version', (tester) async {
    await pump(tester, SettingsState(appVersion: '1.2.3'));
    expect(find.text('dark_mode'), findsOneWidget);
    expect(find.text('legal'), findsOneWidget);
    expect(find.text('version'), findsOneWidget);
    expect(find.text('1.2.3'), findsOneWidget);
    expect(find.text('analytics_tracking'), findsNothing);
    expect(find.text('waste_calendar_notification'), findsNothing);
    expect(find.text('profile_settings'), findsNothing);
  });

  testWidgets('shows only a spinner while notification prefs load', (
    tester,
  ) async {
    await pump(tester, SettingsState(isLoadingNotificationPrefs: true));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('dark_mode'), findsNothing);
  });

  testWidgets('analytics and waste calendar tiles gated by state', (
    tester,
  ) async {
    await pump(
      tester,
      SettingsState(
        isAnalyticsAvailable: true,
        isWasteCalendarNotificationAvailable: true,
      ),
    );
    expect(find.text('analytics_tracking'), findsOneWidget);
    expect(find.text('waste_calendar_notification'), findsOneWidget);
  });

  testWidgets('profile settings tile only when logged in', (tester) async {
    await pump(tester, SettingsState(), loggedIn: true);
    expect(find.text('profile_settings'), findsOneWidget);
  });

  testWidgets('dark mode switch calls controller', (tester) async {
    final fake = await pump(tester, SettingsState(isDarkMode: true));
    await tester.tap(find.byType(CommonSwitchToggle).first);
    await tester.pump();
    expect(fake.lastDarkMode, false);
  });

  testWidgets('analytics switch calls controller', (tester) async {
    final fake = await pump(
      tester,
      SettingsState(isAnalyticsAvailable: true, isAnalyticsEnabled: false),
    );
    // order: dark mode, analytics
    await tester.tap(find.byType(CommonSwitchToggle).last);
    await tester.pump();
    expect(fake.lastAnalytics, true);
  });
}
