import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/feat/feedback/controller/feedback_controller.dart';
import 'package:template_b/feat/feedback/data/repo_impl/feedback_repo_impl.dart';
import 'package:template_b/feat/feedback/data/service/feedback_service.dart';
import 'package:template_b/feat/feedback/domain/repo/feedback_repo.dart';
import 'package:template_b/feat/feedback/domain/use_case/feedback_usecase.dart';
import 'package:template_b/feat/feedback/model/request/feedback_request_model.dart';
import 'package:template_b/feat/feedback/model/response/feedback_response_model.dart';
import 'package:template_b/feat/feedback/state/feedback_state.dart';

import '../../helpers/mocks.dart';
import '../../helpers/provider_container.dart';

class MockFeedbackService extends Mock implements FeedbackService {}

class MockFeedbackRepo extends Mock implements FeedbackRepo {}

class MockFeedbackUsecase extends Mock implements FeedbackUsecase {}

void main() {
  setUpAll(() {
    registerFallbackValue(FeedbackRequestModel());
  });

  group('FeedbackRequestModel', () {
    test('defaults to empty strings', () {
      final m = FeedbackRequestModel();
      expect(m.toJson(), {'email': '', 'information': ''});
    });

    test('fromJson and null fallbacks', () {
      final m = FeedbackRequestModel().fromJson({'email': 'a@b.de'});
      expect(m.email, 'a@b.de');
      expect(m.information, '');
      final n = FeedbackRequestModel().fromJson({'email': null});
      expect(n.email, '');
    });
  });

  group('FeedbackResponseModel', () {
    test('fromJson parses', () {
      final m = FeedbackResponseModel().fromJson({
        'message': 'm',
        'success': true,
        'id': '1',
      });
      expect(m.toJson(), {'message': 'm', 'success': true, 'id': '1'});
    });

    test('missing keys default to empty/false', () {
      final m = FeedbackResponseModel().fromJson({});
      expect(m.message, '');
      expect(m.success, false);
      expect(m.id, '');
    });
  });

  test('FeedbackState copyWith', () {
    final s = FeedbackState(false);
    expect(s.copyWith(isLoading: true).isLoading, isTrue);
    expect(s.copyWith().isLoading, isFalse);
  });

  group('FeedbackService', () {
    late MockApiHelper api;
    late FeedbackService service;

    setUp(() {
      api = MockApiHelper();
      service = FeedbackService(apiHelper: api);
    });

    test('posts to feedback endpoint and returns Right', () async {
      final resp = FeedbackResponseModel(message: 'thanks');
      when(
        () => api.postRequest<FeedbackResponseModel>(
          path: any(named: 'path'),
          create: any(named: 'create'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async => Right(resp));

      final res = await service.submit(
        FeedbackRequestModel(email: 'e@e.de', information: 'great'),
      );
      expect(res.getOrElse(() => throw 'x'), same(resp));
      final c = verify(
        () => api.postRequest<FeedbackResponseModel>(
          path: captureAny(named: 'path'),
          create: captureAny(named: 'create'),
          body: captureAny(named: 'body'),
        ),
      ).captured;
      expect(c[0], ApiEndpoints.feedbackConfig);
      expect((c[1] as Function)(), isA<FeedbackResponseModel>());
      expect(c[2], {'email': 'e@e.de', 'information': 'great'});
    });

    test('propagates Left', () async {
      final err = Exception('x');
      when(
        () => api.postRequest<FeedbackResponseModel>(
          path: any(named: 'path'),
          create: any(named: 'create'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async => Left(err));
      expect(
        await service.submit(FeedbackRequestModel()),
        Left<Exception, FeedbackResponseModel>(err),
      );
    });
  });

  group('FeedbackRepoImpl / FeedbackUsecase', () {
    test('repo delegates', () async {
      final service = MockFeedbackService();
      final repo = FeedbackRepoImpl(feedbackService: service);
      final ok = FeedbackResponseModel(message: 'ok');
      when(() => service.submit(any())).thenAnswer((_) async => Right(ok));
      expect((await repo.submit(FeedbackRequestModel())).isRight(), isTrue);
      final err = Exception('e');
      when(() => service.submit(any())).thenAnswer((_) async => Left(err));
      expect(
        await repo.submit(FeedbackRequestModel()),
        Left<Exception, FeedbackResponseModel>(err),
      );
    });

    test('usecase delegates and propagates', () async {
      final repo = MockFeedbackRepo();
      final uc = FeedbackUsecase(feedbackRepo: repo);
      final req = FeedbackRequestModel(email: 'a');
      final ok = FeedbackResponseModel(message: 'ok');
      when(() => repo.submit(req)).thenAnswer((_) async => Right(ok));
      expect((await uc(req)).getOrElse(() => throw 'x'), same(ok));
      final err = Exception('e');
      when(() => repo.submit(req)).thenAnswer((_) async => Left(err));
      expect(await uc(req), Left<Exception, FeedbackResponseModel>(err));
    });

    test('provider wiring from service override', () async {
      final service = MockFeedbackService();
      when(
        () => service.submit(any()),
      ).thenAnswer((_) async => Right(FeedbackResponseModel(message: 'wired')));
      final c = makeContainer(
        overrides: [feedbackServiceProvider.overrideWithValue(service)],
      );
      final r = await c.read(feedbackUseCaseProvider)(FeedbackRequestModel());
      expect(r.getOrElse(() => throw 'x').message, 'wired');
    });
  });

  group('FeedbackController', () {
    late MockFeedbackUsecase usecase;
    late ProviderContainer container;

    setUp(() {
      usecase = MockFeedbackUsecase();
      container = makeContainer(
        overrides: [feedbackUseCaseProvider.overrideWithValue(usecase)],
      );
    });

    Future<void> submit(
      void Function(String) onSuccess,
      void Function(String) onError,
    ) => container
        .read(feedbackControllerProvider.notifier)
        .submitForm(
          email: 'e@e.de',
          informatiom: 'info',
          onError: onError,
          onSuccess: onSuccess,
        );

    test('loading -> success', () async {
      final completer = Completer<Either<Exception, FeedbackResponseModel>>();
      when(() => usecase.call(any())).thenAnswer((_) => completer.future);
      String? ok;
      final f = submit((m) => ok = m, (_) {});
      await Future<void>.delayed(Duration.zero);
      expect(container.read(feedbackControllerProvider).isLoading, isTrue);
      completer.complete(Right(FeedbackResponseModel(message: 'thx')));
      await f;
      expect(ok, 'thx');
      expect(container.read(feedbackControllerProvider).isLoading, isFalse);
      final req =
          verify(() => usecase.call(captureAny())).captured.single
              as FeedbackRequestModel;
      expect(req.email, 'e@e.de');
      expect(req.information, 'info');
    });

    test('null message becomes empty string', () async {
      when(
        () => usecase.call(any()),
      ).thenAnswer((_) async => Right(FeedbackResponseModel()));
      String? ok;
      await submit((m) => ok = m, (_) {});
      expect(ok, '');
    });

    test('Left -> onError and loading reset', () async {
      when(
        () => usecase.call(any()),
      ).thenAnswer((_) async => Left(Exception('nope')));
      String? err;
      await submit((_) => fail('no'), (m) => err = m);
      expect(err, contains('nope'));
      expect(container.read(feedbackControllerProvider).isLoading, isFalse);
    });

    test('throw -> onError and loading reset', () async {
      when(() => usecase.call(any())).thenThrow(StateError('crash'));
      String? err;
      await submit((_) => fail('no'), (m) => err = m);
      expect(err, contains('crash'));
      expect(container.read(feedbackControllerProvider).isLoading, isFalse);
    });
  });
}
