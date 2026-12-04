import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/theme_config/data/datasources/theme_local_datasource.dart';
import 'package:template_b/theme_config/data/datasources/theme_remote_datasource.dart';
import 'package:template_b/theme_config/data/models/theme_config_response_model.dart';
import 'package:template_b/theme_config/data/repositories/theme_config_repository_impl.dart';
import 'package:template_b/theme_config/domain/usecases/get_theme_config_usecase.dart';
import 'package:theme/theme.dart';

import '../helpers/core_auth_helpers.dart';
import '../helpers/mocks.dart';
import '../helpers/provider_container.dart';

class MockRemote extends Mock implements ThemeRemoteDataSource {}

class MockLocal extends Mock implements ThemeLocalDataSource {}

const _theme = AppTheme(
  colors: AppColors.defaultColors,
  font: AppFont.defaultFont,
  title: 'Cached',
);

void main() {
  // This build reads this config from the bundled assets/config JSON
  // (also in live mode); covered in test/offline/offline_mode_test.dart.

  final error = Exception('offline');

  group('ThemeConfigResponseModel', () {
    test('parses data', () {
      final m = ThemeConfigResponseModel().fromJson({
        'data': {'title': 'Hello', 'enableAuth': false},
      });
      expect(m.data?.title, 'Hello');
      expect(m.data?.enableAuth, isFalse);
    });

    test('missing data -> null', () {
      expect(ThemeConfigResponseModel().fromJson({}).data, isNull);
    });

    test('toJson wraps data', () {
      expect(ThemeConfigResponseModel().toJson(), {'data': null});
      final m = ThemeConfigResponseModel(data: _theme);
      expect((m.toJson()['data'] as Map)['title'], 'Cached');
    });

    test('non-map data throws TypeError', () {
      expect(
        () => ThemeConfigResponseModel().fromJson({'data': 'x'}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('ThemeRemoteDataSourceImpl', () {});

  group('ThemeLocalDataSourceImpl', () {
    test('getCached returns null without cache', () async {
      final ds = ThemeLocalDataSourceImpl(
        preferenceManager: await makeRealPrefs(),
      );
      expect(await ds.getCached(), isNull);
    });

    test('cache then getCached round-trips', () async {
      final ds = ThemeLocalDataSourceImpl(
        preferenceManager: await makeRealPrefs(),
      );
      await ds.cache(_theme);
      final cached = await ds.getCached();
      expect(cached?.title, 'Cached');
    });

    test('getCached swallows corrupt JSON and returns null', () async {
      final prefs = await makeRealPrefs({'theme_config_cache': '{not json'});
      expect(
        await ThemeLocalDataSourceImpl(preferenceManager: prefs).getCached(),
        isNull,
      );
    });

    test('clearCache removes the entry', () async {
      final prefs = await makeRealPrefs({
        'theme_config_cache': jsonEncode(_theme.toJson()),
      });
      final ds = ThemeLocalDataSourceImpl(preferenceManager: prefs);
      expect(await ds.getCached(), isNotNull);
      await ds.clearCache();
      expect(await ds.getCached(), isNull);
    });
  });

  group('ThemeConfigRepositoryImpl', () {
    late MockRemote remote;
    late MockLocal local;
    late ThemeConfigRepositoryImpl repo;

    setUp(() {
      remote = MockRemote();
      local = MockLocal();
      repo = ThemeConfigRepositoryImpl(
        remoteDataSource: remote,
        localDataSource: local,
      );
    });

    test('returns remote theme', () async {
      when(
        () => remote.fetchThemeConfig(),
      ).thenAnswer((_) async => Right(ThemeConfigResponseModel(data: _theme)));
      final r = await repo.getThemeConfig();
      expect(r.getOrElse(() => AppTheme.defaultTheme).title, 'Cached');
      verifyNever(() => local.getCached());
    });

    test('remote success without data -> Left', () async {
      when(
        () => remote.fetchThemeConfig(),
      ).thenAnswer((_) async => Right(ThemeConfigResponseModel()));
      final r = await repo.getThemeConfig();
      expect(r.isLeft(), isTrue);
    });

    test('remote failure falls back to cache', () async {
      when(
        () => remote.fetchThemeConfig(),
      ).thenAnswer((_) async => Left(error));
      when(() => local.getCached()).thenAnswer((_) async => _theme);
      final r = await repo.getThemeConfig();
      expect(r.isRight(), isTrue);
    });

    test('remote failure without cache -> original error', () async {
      when(
        () => remote.fetchThemeConfig(),
      ).thenAnswer((_) async => Left(error));
      when(() => local.getCached()).thenAnswer((_) async => null);
      final r = await repo.getThemeConfig();
      expect(r, Left<Exception, AppTheme>(error));
    });
  });

  test('GetThemeConfigUseCase delegates to repository provider', () async {
    final remote = MockRemote();
    when(
      () => remote.fetchThemeConfig(),
    ).thenAnswer((_) async => Right(ThemeConfigResponseModel(data: _theme)));
    final c = makeContainer(
      overrides: [
        themeRemoteDataSourceProvider.overrideWithValue(remote),
        themeLocalDataSourceProvider.overrideWithValue(MockLocal()),
      ],
    );
    final r = await c.read(getThemeConfigUseCaseProvider)(const NoParams());
    expect(r.isRight(), isTrue);
  });
}
