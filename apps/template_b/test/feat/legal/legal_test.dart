import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/feat/legal/constant/legal_type.dart';
import 'package:template_b/feat/legal/controller/legal_controller.dart';
import 'package:template_b/feat/legal/data/repo_impl/legal_repo_impl.dart';
import 'package:template_b/feat/legal/data/service/legal_service.dart';
import 'package:template_b/feat/legal/domain/repo/legal_repo.dart';
import 'package:template_b/feat/legal/domain/use_case/legal_usecase.dart';
import 'package:template_b/feat/legal/model/request/legal_request_model.dart';
import 'package:template_b/feat/legal/model/response/legal_response_model.dart';
import 'package:template_b/feat/legal/state/legal_state.dart';

import '../../helpers/mocks.dart';
import '../../helpers/provider_container.dart';

class MockLegalService extends Mock implements LegalService {}

class MockLegalRepo extends Mock implements LegalRepo {}

class MockLegalUsecase extends Mock implements LegalUsecase {}

void main() {
  // This build reads this config from the bundled assets/config JSON
  // (also in live mode); covered in test/offline/offline_mode_test.dart.

  setUpAll(() {
    registerFallbackValue(LegalRequestModel(legalType: LegalType.imprint));
  });

  group('LegalType', () {
    test('names match backend slugs', () {
      expect(LegalType.termsOfUse.name, 'terms-of-use');
      expect(LegalType.imprint.name, 'imprint');
      expect(LegalType.privacyPolicy.name, 'privacy-policy');
      expect(LegalType.accessibility.name, 'accessibility');
      expect(LegalType.values.length, 4);
    });
  });

  group('LegalRequestModel', () {
    test('toJson uses slug', () {
      expect(LegalRequestModel(legalType: LegalType.termsOfUse).toJson(), {
        'legalType': 'terms-of-use',
      });
    });

    test('fromJson resolves legalType and legal_type', () {
      final base = LegalRequestModel(legalType: LegalType.imprint);
      expect(
        base.fromJson({'legalType': 'accessibility'}).legalType,
        LegalType.accessibility,
      );
      expect(
        base.fromJson({'legal_type': 'terms-of-use'}).legalType,
        LegalType.termsOfUse,
      );
    });

    test('fromJson falls back to privacyPolicy for unknown/missing', () {
      final base = LegalRequestModel(legalType: LegalType.imprint);
      expect(
        base.fromJson({'legalType': 'zzz'}).legalType,
        LegalType.privacyPolicy,
      );
      expect(base.fromJson({}).legalType, LegalType.privacyPolicy);
    });
  });

  group('LegalResponseModel', () {
    final json = {
      'success': true,
      'message': 'ok',
      'timestamp': 't',
      'path': '/p',
      'statusCode': 200,
      'data': [
        {
          'key': 'imprint',
          'title': 'Imprint',
          'action': {'type': 'url_webview', 'target': 'x'},
        },
        {'key': 'privacy', 'title': 'Privacy'},
      ],
    };

    test('fromJson parses nested data and actions', () {
      final m = LegalResponseModel().fromJson(json);
      expect(m.success, true);
      expect(m.statusCode, 200);
      expect(m.path, '/p');
      expect(m.data, hasLength(2));
      expect(m.data![0].key, 'imprint');
      expect(m.data![0].action?.type, 'url_webview');
      expect(m.data![0].action?.target, 'x');
      expect(m.data![1].action, isNull);
    });

    test('toJson serialises data list', () {
      final out = LegalResponseModel().fromJson(json).toJson();
      expect(out['success'], true);
      final data = out['data'] as List;
      expect(data, hasLength(2));
      expect((data[0] as Map)['key'], 'imprint');
      expect(((data[0] as Map)['action'] as Map)['type'], 'url_webview');
      expect((data[1] as Map)['action'], isNull);
    });

    test('missing keys give nulls and null data', () {
      final m = LegalResponseModel().fromJson({});
      expect(m.success, isNull);
      expect(m.data, isNull);
      expect(m.toJson()['data'], isNull);
    });

    test('empty data list', () {
      expect(LegalResponseModel().fromJson({'data': []}).data, isEmpty);
    });

    test('wrong types throw', () {
      expect(
        () => LegalResponseModel().fromJson({'success': 'x'}),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => LegalResponseModel().fromJson({'data': 'x'}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  test('LegalState copyWith keeps unspecified values', () {
    final model = LegalResponseModel(success: true);
    final s = LegalState(model, false);
    expect(s.copyWith(isLoading: true).legalResponseModel, same(model));
    expect(s.copyWith().isLoading, isFalse);
  });

  group('LegalService', () {
    late MockApiHelper api;
    late LegalService service;
    setUp(() {
      api = MockApiHelper();
      service = LegalService(apiHelper: api);
    });
  });

  group('LegalRepoImpl / LegalUsecase', () {
    final req = LegalRequestModel(legalType: LegalType.imprint);

    test('repo delegates', () async {
      final s = MockLegalService();
      final repo = LegalRepoImpl(legalService: s);
      final ok = LegalResponseModel(success: true);
      when(() => s.getLegalConfig(any())).thenAnswer((_) async => Right(ok));
      expect(
        (await repo.getLegalConfig(req)).getOrElse(() => throw 'x'),
        same(ok),
      );
      final err = Exception('e');
      when(() => s.getLegalConfig(any())).thenAnswer((_) async => Left(err));
      expect(
        await repo.getLegalConfig(req),
        Left<Exception, LegalResponseModel>(err),
      );
    });

    test('usecase delegates', () async {
      final r = MockLegalRepo();
      final uc = LegalUsecase(legalRepo: r);
      final ok = LegalResponseModel(success: true);
      when(() => r.getLegalConfig(req)).thenAnswer((_) async => Right(ok));
      expect((await uc(req)).getOrElse(() => throw 'x'), same(ok));
      final err = Exception('e');
      when(() => r.getLegalConfig(req)).thenAnswer((_) async => Left(err));
      expect(await uc(req), Left<Exception, LegalResponseModel>(err));
    });

    test('provider wiring', () async {
      final s = MockLegalService();
      when(
        () => s.getLegalConfig(any()),
      ).thenAnswer((_) async => Right(LegalResponseModel(message: 'wired')));
      final c = makeContainer(
        overrides: [legalServiceProvider.overrideWithValue(s)],
      );
      final r = await c.read(legalUsecaseProvider)(req);
      expect(r.getOrElse(() => throw 'x').message, 'wired');
      expect(c.read(legalRepoImplProvider), isA<LegalRepoImpl>());
    });
  });

  group('LegalController', () {
    late MockLegalUsecase usecase;
    late ProviderContainer container;

    setUp(() {
      usecase = MockLegalUsecase();
      container = makeContainer(
        overrides: [legalUsecaseProvider.overrideWithValue(usecase)],
      );
    });

    test('initial state', () {
      final s = container.read(legalControllerProvider);
      expect(s.isLoading, isFalse);
      expect(s.legalResponseModel, isNull);
    });

    test('loading -> data', () async {
      final completer = Completer<Either<Exception, LegalResponseModel>>();
      when(() => usecase(any())).thenAnswer((_) => completer.future);
      final f = container
          .read(legalControllerProvider.notifier)
          .getLegal(legalType: LegalType.imprint, onError: (_) {});
      await Future<void>.delayed(Duration.zero);
      expect(container.read(legalControllerProvider).isLoading, isTrue);
      final resp = LegalResponseModel(success: true);
      completer.complete(Right(resp));
      await f;
      final s = container.read(legalControllerProvider);
      expect(s.isLoading, isFalse);
      expect(s.legalResponseModel, same(resp));
      final sent =
          verify(() => usecase(captureAny())).captured.single
              as LegalRequestModel;
      expect(sent.legalType, LegalType.imprint);
    });

    test('Left -> onError, loading reset, no data', () async {
      when(
        () => usecase(any()),
      ).thenAnswer((_) async => Left(Exception('fail')));
      String? err;
      await container
          .read(legalControllerProvider.notifier)
          .getLegal(legalType: LegalType.imprint, onError: (m) => err = m);
      expect(err, contains('fail'));
      final s = container.read(legalControllerProvider);
      expect(s.isLoading, isFalse);
      expect(s.legalResponseModel, isNull);
    });

    test('thrown error -> onError, loading reset', () async {
      when(() => usecase(any())).thenThrow(StateError('crash'));
      String? err;
      await container
          .read(legalControllerProvider.notifier)
          .getLegal(legalType: LegalType.imprint, onError: (m) => err = m);
      expect(err, contains('crash'));
      expect(container.read(legalControllerProvider).isLoading, isFalse);
    });
  });
}
