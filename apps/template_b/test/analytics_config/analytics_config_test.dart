import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/analytics_config/data/datasources/analytics_config_remote_datasource.dart';
import 'package:template_b/analytics_config/data/models/analytics_config.dart';
import 'package:template_b/analytics_config/data/models/analytics_config_response_model.dart';
import 'package:template_b/analytics_config/data/repositories/analytics_config_repository_impl.dart';
import 'package:template_b/analytics_config/domain/usecases/get_analytics_config_usecase.dart';
import 'package:template_b/analytics_config/presentation/analytics_config_provider.dart';
import 'package:template_b/analytics_config/presentation/analytics_consent_provider.dart';
import 'package:template_b/analytics_config/presentation/widgets/analytics_consent_dialog.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/core/constants/storage_keys.dart';

import '../helpers/core_auth_helpers.dart';
import '../helpers/mocks.dart';
import '../helpers/profile_l10n.dart';
import '../helpers/provider_container.dart';

class MockRemote extends Mock implements AnalyticsConfigRemoteDataSource {}

AnalyticsConfigResponseModel _resp(Map<String, dynamic>? data) =>
    AnalyticsConfigResponseModel().fromJson({'data': data});

void main() {
  final error = Exception('x');

  group('AnalyticsConfigResponseModel.fromJson', () {
    test('parses full payload, siteId number is stringified', () {
      final c = _resp({
        'isEnabled': true,
        'matomoUrl': 'https://m.example',
        'siteId': 7,
        'tokenAuth': 'tok',
        'contentBaseUrl': 'https://app.example',
      }).data!;
      expect(c.isEnabled, isTrue);
      expect(c.matomoUrl, 'https://m.example');
      expect(c.siteId, '7');
      expect(c.tokenAuth, 'tok');
      expect(c.contentBaseUrl, 'https://app.example');
    });

    test('missing keys use safe defaults', () {
      final c = _resp({}).data!;
      expect(c.isEnabled, isFalse);
      expect(c.matomoUrl, '');
      expect(c.siteId, '');
      expect(c.tokenAuth, isNull);
      expect(c.contentBaseUrl, isNull);
    });

    test('missing data -> null data', () {
      expect(_resp(null).data, isNull);
      expect(AnalyticsConfigResponseModel().fromJson({}).data, isNull);
    });

    test('wrong type for isEnabled throws TypeError', () {
      expect(() => _resp({'isEnabled': 'yes'}), throwsA(isA<TypeError>()));
    });

    test('toJson mirrors data (nulls when absent)', () {
      expect(AnalyticsConfigResponseModel().toJson()['isEnabled'], isNull);
      final json = _resp({'isEnabled': true, 'siteId': 3}).toJson();
      expect(json['isEnabled'], isTrue);
      expect(json['siteId'], '3');
    });
  });

  test('AnalyticsConfig.disabled', () {
    const c = AnalyticsConfig.disabled();
    expect(c.isEnabled, isFalse);
    expect(c.matomoUrl, '');
    expect(c.siteId, '');
    expect(c.tokenAuth, isNull);
    expect(c.contentBaseUrl, isNull);
  });

  test('remote datasource GETs analytics endpoint', () async {
    final api = MockApiHelper();
    when(
      () => api.getRequest<AnalyticsConfigResponseModel>(
        path: any(named: 'path'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(_resp({'isEnabled': true})));
    final r = await AnalyticsConfigRemoteDataSourceImpl(
      api,
    ).fetchAnalyticsConfig();
    expect(r.isRight(), isTrue);
    verify(
      () => api.getRequest<AnalyticsConfigResponseModel>(
        path: ApiEndpoints.analyticsConfig,
        create: any(named: 'create'),
      ),
    ).called(1);

    when(
      () => api.getRequest<AnalyticsConfigResponseModel>(
        path: any(named: 'path'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Left(error));
    expect(
      (await AnalyticsConfigRemoteDataSourceImpl(
        api,
      ).fetchAnalyticsConfig()).isLeft(),
      isTrue,
    );
  });

  group('AnalyticsConfigRepositoryImpl', () {
    late MockRemote remote;
    late AnalyticsConfigRepositoryImpl repo;
    setUp(() {
      remote = MockRemote();
      repo = AnalyticsConfigRepositoryImpl(remoteDataSource: remote);
    });

    test('enabled config is passed through', () async {
      when(() => remote.fetchAnalyticsConfig()).thenAnswer(
        (_) async => Right(
          _resp({
            'isEnabled': true,
            'matomoUrl': 'u',
            'siteId': 2,
            'tokenAuth': 't',
          }),
        ),
      );
      final c = (await repo.getAnalyticsConfig()).getOrElse(
        () => const AnalyticsConfig.disabled(),
      );
      expect(c.isEnabled, isTrue);
      expect(c.matomoUrl, 'u');
      expect(c.siteId, '2');
      expect(c.tokenAuth, 't');
    });

    test('isEnabled false -> disabled', () async {
      when(() => remote.fetchAnalyticsConfig()).thenAnswer(
        (_) async => Right(_resp({'isEnabled': false, 'matomoUrl': 'u'})),
      );
      final c = (await repo.getAnalyticsConfig()).getOrElse(
        () => const AnalyticsConfig(isEnabled: true, matomoUrl: '', siteId: ''),
      );
      expect(c.isEnabled, isFalse);
      expect(c.matomoUrl, '');
    });

    test('missing data -> disabled', () async {
      when(
        () => remote.fetchAnalyticsConfig(),
      ).thenAnswer((_) async => Right(_resp(null)));
      final r = await repo.getAnalyticsConfig();
      expect(r.isRight(), isTrue);
      expect(
        r
            .getOrElse(
              () => const AnalyticsConfig(
                isEnabled: true,
                matomoUrl: '',
                siteId: '',
              ),
            )
            .isEnabled,
        isFalse,
      );
    });

    test('failure never surfaces as Left', () async {
      when(
        () => remote.fetchAnalyticsConfig(),
      ).thenAnswer((_) async => Left(error));
      final r = await repo.getAnalyticsConfig();
      expect(r.isRight(), isTrue);
    });
  });

  group('analyticsConfigProvider', () {
    test('resolves to repository config via use case chain', () async {
      final remote = MockRemote();
      when(
        () => remote.fetchAnalyticsConfig(),
      ).thenAnswer((_) async => Right(_resp({'isEnabled': true, 'siteId': 1})));
      final c = makeContainer(
        overrides: [
          analyticsConfigRemoteDataSourceProvider.overrideWithValue(remote),
        ],
      );
      final cfg = await c.read(analyticsConfigProvider.future);
      expect(cfg.isEnabled, isTrue);
      expect(cfg.siteId, '1');
    });

    test('use case Left maps to disabled (never AsyncError)', () async {
      final uc = _FakeUseCase();
      final c = makeContainer(
        overrides: [getAnalyticsConfigUseCaseProvider.overrideWithValue(uc)],
      );
      final cfg = await c.read(analyticsConfigProvider.future);
      expect(cfg.isEnabled, isFalse);
    });
  });

  group('AnalyticsConsentNotifier', () {
    Future<ProviderContainer> build(Map<String, Object> initial) async {
      final prefs = await makeRealPrefs(initial);
      return makeContainer(
        overrides: [preferenceManagerProvider.overrideWithValue(prefs)],
      );
    }

    test('null when never answered (even if granted flag is set)', () async {
      final c = await build({StorageKeys.analyticsConsentGranted: true});
      expect(c.read(analyticsConsentProvider), isNull);
    });

    test('reads stored decision', () async {
      var c = await build({
        StorageKeys.analyticsConsentDecided: true,
        StorageKeys.analyticsConsentGranted: true,
      });
      expect(c.read(analyticsConsentProvider), isTrue);
      c = await build({
        StorageKeys.analyticsConsentDecided: true,
        StorageKeys.analyticsConsentGranted: false,
      });
      expect(c.read(analyticsConsentProvider), isFalse);
    });

    test('setConsent persists and updates state; can be revoked', () async {
      final prefs = await makeRealPrefs();
      final c = makeContainer(
        overrides: [preferenceManagerProvider.overrideWithValue(prefs)],
      );
      expect(c.read(analyticsConsentProvider), isNull);

      await c.read(analyticsConsentProvider.notifier).setConsent(true);
      expect(c.read(analyticsConsentProvider), isTrue);
      expect(prefs.getBool(StorageKeys.analyticsConsentDecided), isTrue);
      expect(prefs.getBool(StorageKeys.analyticsConsentGranted), isTrue);

      await c.read(analyticsConsentProvider.notifier).setConsent(false);
      expect(c.read(analyticsConsentProvider), isFalse);
      expect(prefs.getBool(StorageKeys.analyticsConsentGranted), isFalse);
    });
  });

  group('AnalyticsConsentDialog', () {
    testWidgets('allow and deny buttons trigger their callbacks', (
      tester,
    ) async {
      var allowed = 0;
      var denied = 0;
      await tester.pumpAppL10n(
        AnalyticsConsentDialog(
          onAllow: () => allowed++,
          onDeny: () => denied++,
        ),
      );
      expect(find.text('analytics_consent_title'), findsOneWidget);
      expect(find.text('analytics_consent_message'), findsOneWidget);

      await tester.tap(find.text('analytics_consent_allow'));
      await tester.pump();
      expect((allowed, denied), (1, 0));

      await tester.tap(find.text('analytics_consent_deny'));
      await tester.pump();
      expect((allowed, denied), (1, 1));
    });
  });
}

class _FakeUseCase extends Fake implements GetAnalyticsConfigUseCase {
  @override
  Future<Either<Exception, AnalyticsConfig>> call(NoParams params) async =>
      Left(Exception('x'));
}
