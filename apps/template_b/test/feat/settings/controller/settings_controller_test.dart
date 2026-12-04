import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/analytics_config/data/models/analytics_config.dart';
import 'package:template_b/analytics_config/presentation/analytics_config_provider.dart';
import 'package:template_b/analytics_config/presentation/analytics_consent_provider.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/feat/profile/data/models/notification_prefs_model.dart';
import 'package:template_b/feat/profile/domain/usecases/get_notification_prefs_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/save_notification_prefs_usecase.dart';
import 'package:template_b/feat/settings/controller/settings_controller.dart';
import 'package:theme/theme.dart';

import '../../../helpers/profile_prefs.dart';
import '../../../helpers/provider_container.dart';

class _MockGetPrefs extends Mock implements GetNotificationPrefsUseCase {}

class _MockSavePrefs extends Mock implements SaveNotificationPrefsUseCase {}

void main() {
  late _MockGetPrefs getPrefs;
  late _MockSavePrefs savePrefs;
  late AppPreferenceManager prefs;

  setUpAll(() {
    registerFallbackValue(const SaveNotificationPrefsParams());
  });

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    PackageInfo.setMockInitialValues(
      appName: 'app',
      packageName: 'pkg',
      version: '9.9.9',
      buildNumber: '1',
      buildSignature: '',
    );
    getPrefs = _MockGetPrefs();
    savePrefs = _MockSavePrefs();
    prefs = await makeFakePrefs();
  });

  Future<ProviderContainer> build({AnalyticsConfig? config}) async {
    final c = makeContainer(
      overrides: [
        getNotificationPrefsUseCaseProvider.overrideWithValue(getPrefs),
        saveNotificationPrefsUseCaseProvider.overrideWithValue(savePrefs),
        preferenceManagerProvider.overrideWithValue(prefs),
        analyticsConfigProvider.overrideWith(
          (ref) async => config ?? const AnalyticsConfig.disabled(),
        ),
      ],
    );
    c.listen(settingsControllerProvider, (_, _) {});
    // let the fire-and-forget app version load finish before the test ends
    await Future<void>.delayed(Duration.zero);
    return c;
  }

  test(
    'initial state reflects persisted theme and analytics consent',
    () async {
      prefs = await makeFakePrefs({
        'theme_mode': 'dark',
        StorageKeys.analyticsConsentDecided: true,
        StorageKeys.analyticsConsentGranted: true,
      });
      final c = await build();
      final s = c.read(settingsControllerProvider);
      expect(s.isAnalyticsEnabled, true);
      expect(s.isAnalyticsAvailable, false);
      expect(s.notificationsEnabled, false);
      expect(s.appVersion, '9.9.9');
    },
  );

  test('toggleDarkMode updates state and theme service', () async {
    final c = await build();
    await c.read(settingsControllerProvider.notifier).toggleDarkMode(false);
    expect(c.read(settingsControllerProvider).isDarkMode, false);
    expect(c.read(themeServiceProvider).mode, ThemeMode.light);
    await c.read(settingsControllerProvider.notifier).toggleDarkMode(true);
    expect(c.read(settingsControllerProvider).isDarkMode, true);
    expect(c.read(themeServiceProvider).mode, ThemeMode.dark);
  });

  test('theme changes elsewhere propagate to settings state', () async {
    final c = await build();
    await c.read(themeServiceProvider.notifier).toggleTheme(false);
    expect(c.read(settingsControllerProvider).isDarkMode, false);
  });

  test('toggleAnalytics persists consent', () async {
    final c = await build();
    await c.read(settingsControllerProvider.notifier).toggleAnalytics(true);
    expect(c.read(settingsControllerProvider).isAnalyticsEnabled, true);
    expect(c.read(analyticsConsentProvider), true);
    expect(prefs.getBool(StorageKeys.analyticsConsentGranted), true);
    await c.read(settingsControllerProvider.notifier).toggleAnalytics(false);
    expect(c.read(settingsControllerProvider).isAnalyticsEnabled, false);
  });

  test('analytics availability follows config once resolved', () async {
    final c = await build(
      config: const AnalyticsConfig(
        isEnabled: true,
        matomoUrl: 'http://m',
        siteId: '1',
      ),
    );
    await c.read(analyticsConfigProvider.future);
    expect(c.read(settingsControllerProvider).isAnalyticsAvailable, true);
  });

  test('saveNotificationPrefs success persists flag locally', () async {
    when(
      () => savePrefs.call(any()),
    ).thenAnswer((_) async => Right(NotificationPrefsResponseModel()));
    final c = await build();
    await c
        .read(settingsControllerProvider.notifier)
        .saveNotificationPrefs(notificationsOverride: true);
    final s = c.read(settingsControllerProvider);
    expect(s.notificationsEnabled, true);
    expect(s.isSavingNotificationPrefs, false);
    expect(prefs.getBool(StorageKeys.notificationsEnabled), true);
    final params =
        verify(() => savePrefs.call(captureAny())).captured.single
            as SaveNotificationPrefsParams;
    expect(params.notificationsEnabled, true);
    expect(params.newsletterSubscribed, isNull);
  });

  test('saveNotificationPrefs failure rolls back', () async {
    when(
      () => savePrefs.call(any()),
    ).thenAnswer((_) async => Left(Exception('x')));
    final c = await build();
    await c
        .read(settingsControllerProvider.notifier)
        .saveNotificationPrefs(notificationsOverride: true);
    final s = c.read(settingsControllerProvider);
    expect(s.notificationsEnabled, false);
    expect(s.isSavingNotificationPrefs, false);
    expect(prefs.getBool(StorageKeys.notificationsEnabled), false);
  });

  test('saveNotificationPrefs shows saving flag while in flight', () async {
    final done =
        Future<Either<Exception, NotificationPrefsResponseModel>>.value(
          Right(NotificationPrefsResponseModel()),
        );
    when(() => savePrefs.call(any())).thenAnswer((_) => done);
    final c = await build();
    final seen = <bool>[];
    c.listen(
      settingsControllerProvider,
      (_, n) => seen.add(n.isSavingNotificationPrefs),
    );
    await c
        .read(settingsControllerProvider.notifier)
        .saveNotificationPrefs(notificationsOverride: true);
    expect(seen, containsAllInOrder([true, false]));
  });
}
