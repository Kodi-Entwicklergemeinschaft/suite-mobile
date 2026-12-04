import 'package:dartz/dartz.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart' show NoParams;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/analytics_config/data/models/analytics_config.dart';
import 'package:template_b/analytics_config/presentation/analytics_config_provider.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/feat/profile/data/models/notification_prefs_model.dart';
import 'package:template_b/feat/profile/domain/usecases/get_notification_prefs_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/save_notification_prefs_usecase.dart';
import 'package:template_b/feat/settings/controller/settings_controller.dart';

import '../../../helpers/profile_prefs.dart';
import '../../../helpers/provider_container.dart';

class _MockGet extends Mock implements GetNotificationPrefsUseCase {}

class _MockSave extends Mock implements SaveNotificationPrefsUseCase {}

const _channel = MethodChannel('flutter.baseflow.com/permissions/methods');

void main() {
  late _MockGet getPrefs;
  late _MockSave savePrefs;
  late AppPreferenceManager prefs;
  late PermissionStatus status;
  late PermissionStatus statusAfterRequest;
  late List<String> calls;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerFallbackValue(const SaveNotificationPrefsParams());
    registerFallbackValue(const NoParams());
  });

  setUp(() async {
    PackageInfo.setMockInitialValues(
      appName: 'app',
      packageName: 'pkg',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    status = PermissionStatus.denied;
    statusAfterRequest = PermissionStatus.granted;
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          calls.add(call.method);
          switch (call.method) {
            case 'checkPermissionStatus':
              return status.index;
            case 'requestPermissions':
              return {Permission.notification.value: statusAfterRequest.index};
            case 'openAppSettings':
              return true;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_channel, null),
    );
    getPrefs = _MockGet();
    savePrefs = _MockSave();
    prefs = await makeFakePrefs();
    when(
      () => savePrefs.call(any()),
    ).thenAnswer((_) async => Right(NotificationPrefsResponseModel()));
  });

  Future<ProviderContainer> build() async {
    final c = makeContainer(
      overrides: [
        getNotificationPrefsUseCaseProvider.overrideWithValue(getPrefs),
        saveNotificationPrefsUseCaseProvider.overrideWithValue(savePrefs),
        preferenceManagerProvider.overrideWithValue(prefs),
        analyticsConfigProvider.overrideWith(
          (ref) async => const AnalyticsConfig.disabled(),
        ),
      ],
    );
    c.listen(settingsControllerProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    return c;
  }

  SettingsNotifier notifier(ProviderContainer c) =>
      c.read(settingsControllerProvider.notifier);

  test(
    'refreshDevicePermissionStatus reflects granted OS permission',
    () async {
      status = PermissionStatus.granted;
      final c = await build();
      await notifier(c).refreshDevicePermissionStatus();
      final s = c.read(settingsControllerProvider);
      expect(s.deviceNotificationGranted, true);
      expect(s.deviceNotificationPermanentlyDenied, false);
    },
  );

  test('refreshDevicePermissionStatus detects permanently denied', () async {
    status = PermissionStatus.permanentlyDenied;
    final c = await build();
    await notifier(c).refreshDevicePermissionStatus();
    final s = c.read(settingsControllerProvider);
    expect(s.deviceNotificationGranted, false);
    expect(s.deviceNotificationPermanentlyDenied, true);
  });

  test('restricted counts as permanently denied', () async {
    status = PermissionStatus.restricted;
    final c = await build();
    await notifier(c).refreshDevicePermissionStatus();
    expect(
      c.read(settingsControllerProvider).deviceNotificationPermanentlyDenied,
      true,
    );
  });

  test('recheck after permission just granted saves enabled prefs', () async {
    final c = await build();
    await notifier(c).refreshDevicePermissionStatus();
    expect(c.read(settingsControllerProvider).deviceNotificationGranted, false);

    status = PermissionStatus.granted;
    await notifier(c).recheckDeviceNotificationPermission();
    final s = c.read(settingsControllerProvider);
    expect(s.deviceNotificationGranted, true);
    expect(s.notificationsEnabled, true);
    final params =
        verify(() => savePrefs.call(captureAny())).captured.single
            as SaveNotificationPrefsParams;
    expect(params.notificationsEnabled, true);
  });

  test('recheck without a new grant does not save', () async {
    final c = await build();
    await notifier(c).recheckDeviceNotificationPermission();
    expect(c.read(settingsControllerProvider).notificationsEnabled, false);
    verifyNever(() => savePrefs.call(any()));
  });

  test('loadNotificationPrefs success stores backend values', () async {
    status = PermissionStatus.granted;
    when(() => getPrefs.call(any())).thenAnswer(
      (_) async => Right(
        NotificationPrefsResponseModel(
          data: NotificationPrefsData(
            notificationsEnabled: true,
            newsletterSubscribed: true,
            wasteCalendarNotificationsEnabled: false,
          ),
        ),
      ),
    );
    final c = await build();
    await notifier(c).loadNotificationPrefs();
    final s = c.read(settingsControllerProvider);
    expect(s.isLoadingNotificationPrefs, false);
    expect(s.deviceNotificationGranted, true);
    expect(s.notificationsEnabled, true);
    expect(s.newsletterSubscribed, true);
    expect(s.isWasteCalendarNotificationAvailable, false);
    expect(prefs.getBool(StorageKeys.notificationsEnabled), true);
    expect(prefs.getBool(StorageKeys.newsletterEnabled), true);
  });

  test(
    'loadNotificationPrefs failure keeps defaults but ends loading',
    () async {
      status = PermissionStatus.permanentlyDenied;
      when(
        () => getPrefs.call(any()),
      ).thenAnswer((_) async => Left(Exception('offline')));
      final c = await build();
      await notifier(c).loadNotificationPrefs();
      final s = c.read(settingsControllerProvider);
      expect(s.isLoadingNotificationPrefs, false);
      expect(s.notificationsEnabled, false);
      expect(s.deviceNotificationPermanentlyDenied, true);
    },
  );

  test('loadNotificationPrefs with empty data falls back to false', () async {
    when(
      () => getPrefs.call(any()),
    ).thenAnswer((_) async => Right(NotificationPrefsResponseModel()));
    final c = await build();
    await notifier(c).loadNotificationPrefs();
    final s = c.read(settingsControllerProvider);
    expect(s.notificationsEnabled, false);
    expect(s.newsletterSubscribed, false);
  });

  test('requestOrRedirectToSettings grants and saves prefs', () async {
    final c = await build();
    await notifier(c).requestOrRedirectToSettings();
    final s = c.read(settingsControllerProvider);
    expect(calls, contains('requestPermissions'));
    expect(s.deviceNotificationGranted, true);
    expect(s.notificationsEnabled, true);
    expect(notifier(c).askedThisSession, true);
    verify(() => savePrefs.call(any())).called(1);
  });

  test('requestOrRedirectToSettings denied does not save', () async {
    statusAfterRequest = PermissionStatus.denied;
    final c = await build();
    await notifier(c).requestOrRedirectToSettings();
    final s = c.read(settingsControllerProvider);
    expect(s.deviceNotificationGranted, false);
    expect(s.deviceNotificationPermanentlyDenied, false);
    expect(s.notificationsEnabled, false);
    verifyNever(() => savePrefs.call(any()));
  });

  test('requestOrRedirectToSettings permanent denial is recorded', () async {
    statusAfterRequest = PermissionStatus.permanentlyDenied;
    final c = await build();
    await notifier(c).requestOrRedirectToSettings();
    expect(
      c.read(settingsControllerProvider).deviceNotificationPermanentlyDenied,
      true,
    );
  });

  test(
    'second request opens app settings instead of prompting again',
    () async {
      statusAfterRequest = PermissionStatus.denied;
      final c = await build();
      await notifier(c).requestOrRedirectToSettings();
      calls.clear();
      await notifier(c).requestOrRedirectToSettings();
      expect(calls, contains('openAppSettings'));
      expect(calls, isNot(contains('requestPermissions')));
    },
  );

  test('permanently denied state goes straight to app settings', () async {
    status = PermissionStatus.permanentlyDenied;
    final c = await build();
    await notifier(c).refreshDevicePermissionStatus();
    calls.clear();
    await notifier(c).requestOrRedirectToSettings();
    expect(calls, ['openAppSettings']);
  });
}
