import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/feat/contact/controller/contact_controller.dart';
import 'package:template_b/feat/contact/data/repo_impl/contact_repo_impl.dart';
import 'package:template_b/feat/contact/data/service/contact_service.dart';
import 'package:template_b/feat/contact/domain/repo/contact_repo.dart';
import 'package:template_b/feat/contact/domain/use_case/contact_usecase.dart';
import 'package:template_b/feat/contact/model/request/contact_request_model.dart';
import 'package:template_b/feat/contact/model/response/contact_response_model.dart';
import 'package:template_b/feat/contact/state/contact_state.dart';

import '../../helpers/mocks.dart';
import '../../helpers/provider_container.dart';

class MockContactService extends Mock implements ContactService {}

class MockContactRepo extends Mock implements ContactRepo {}

class MockContactUsecase extends Mock implements ContactUsecase {}

void main() {
  setUpAll(() {
    registerFallbackValue(ContactRequestModel());
  });

  group('ContactRequestModel', () {
    test('toJson contains all fields', () {
      final m = ContactRequestModel(
        firstName: 'A',
        lastName: 'B',
        email: 'a@b.de',
        phoneNumber: '123',
        message: 'hi',
      );
      expect(m.toJson(), {
        'firstName': 'A',
        'lastName': 'B',
        'email': 'a@b.de',
        'phoneNumber': '123',
        'message': 'hi',
      });
    });

    test('fromJson round trip and nulls', () {
      final m = ContactRequestModel().fromJson({
        'firstName': 'A',
        'email': 'e',
      });
      expect(m.firstName, 'A');
      expect(m.email, 'e');
      expect(m.lastName, isNull);
      expect(m.toJson()['message'], isNull);
    });

    test('fromJson throws on wrong type', () {
      expect(
        () => ContactRequestModel().fromJson({'firstName': 5}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('ContactResponseModel', () {
    test('fromJson parses fields', () {
      final m = ContactResponseModel().fromJson({
        'success': true,
        'message': 'ok',
        'id': '1',
      });
      expect(m.success, true);
      expect(m.message, 'ok');
      expect(m.id, '1');
      expect(m.toJson(), {'success': true, 'message': 'ok', 'id': '1'});
    });

    test('missing keys give nulls', () {
      final m = ContactResponseModel().fromJson({});
      expect(m.success, isNull);
      expect(m.message, isNull);
      expect(m.id, isNull);
    });

    test('wrong type throws', () {
      expect(
        () => ContactResponseModel().fromJson({'success': 'yes'}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('ContactState', () {
    test('copyWith', () {
      final s = ContactState(false);
      expect(s.copyWith(isLoading: true).isLoading, isTrue);
      expect(s.copyWith().isLoading, isFalse);
    });
  });

  group('ContactService', () {
    late MockApiHelper api;
    late ContactService service;

    setUp(() {
      api = MockApiHelper();
      service = ContactService(apiHelper: api);
    });

    test('posts to contact endpoint with body and returns Right', () async {
      final response = ContactResponseModel(success: true, message: 'm');
      when(
        () => api.postRequest<ContactResponseModel>(
          path: any(named: 'path'),
          create: any(named: 'create'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async => Right(response));

      final res = await service.submit(
        ContactRequestModel(firstName: 'A', email: 'e@e.de'),
      );

      expect(res.isRight(), isTrue);
      expect(res.getOrElse(() => throw 'x'), same(response));
      final captured = verify(
        () => api.postRequest<ContactResponseModel>(
          path: captureAny(named: 'path'),
          create: captureAny(named: 'create'),
          body: captureAny(named: 'body'),
        ),
      ).captured;
      expect(captured[0], ApiEndpoints.contactUsConfig);
      expect((captured[1] as Function)(), isA<ContactResponseModel>());
      expect((captured[2] as Map)['firstName'], 'A');
      expect((captured[2] as Map)['email'], 'e@e.de');
    });

    test('propagates Left', () async {
      final err = Exception('boom');
      when(
        () => api.postRequest<ContactResponseModel>(
          path: any(named: 'path'),
          create: any(named: 'create'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async => Left(err));

      final res = await service.submit(ContactRequestModel());
      expect(res, Left<Exception, ContactResponseModel>(err));
    });
  });

  group('ContactRepoImpl / ContactUsecase', () {
    test('repo delegates Right and Left to service', () async {
      final service = MockContactService();
      final repo = ContactRepoImpl(contactService: service);
      final ok = ContactResponseModel(message: 'x');
      when(() => service.submit(any())).thenAnswer((_) async => Right(ok));
      expect((await repo.submit(ContactRequestModel())).isRight(), isTrue);

      final err = Exception('e');
      when(() => service.submit(any())).thenAnswer((_) async => Left(err));
      expect(
        await repo.submit(ContactRequestModel()),
        Left<Exception, ContactResponseModel>(err),
      );
    });

    test('usecase delegates to repo and propagates errors', () async {
      final repo = MockContactRepo();
      final uc = ContactUsecase(contactRepo: repo);
      final req = ContactRequestModel(email: 'a');
      final ok = ContactResponseModel(message: 'x');
      when(() => repo.submit(req)).thenAnswer((_) async => Right(ok));
      final r = await uc(req);
      expect(r.getOrElse(() => throw 'x'), same(ok));

      final err = Exception('e');
      when(() => repo.submit(req)).thenAnswer((_) async => Left(err));
      expect(await uc(req), Left<Exception, ContactResponseModel>(err));
    });

    test('provider wiring builds from service override', () async {
      final service = MockContactService();
      final ok = ContactResponseModel(message: 'wired');
      when(() => service.submit(any())).thenAnswer((_) async => Right(ok));
      final c = makeContainer(
        overrides: [contactServiceProvider.overrideWithValue(service)],
      );
      final r = await c.read(contactUseCaseProvider)(ContactRequestModel());
      expect(r.getOrElse(() => throw 'x').message, 'wired');
    });
  });

  group('ContactController', () {
    late MockContactUsecase usecase;
    late ProviderContainer container;

    setUp(() {
      usecase = MockContactUsecase();
      container = makeContainer(
        overrides: [contactUseCaseProvider.overrideWithValue(usecase)],
      );
    });

    Future<void> submit({
      required void Function(String) onSuccess,
      required void Function(String) onError,
    }) => container
        .read(contactControllerProvider.notifier)
        .submitForm(
          email: 'e@e.de',
          firstName: 'F',
          phoneNumber: '1',
          lastName: 'L',
          message: 'M',
          onSuccess: onSuccess,
          onError: onError,
        );

    test('initial state not loading', () {
      expect(container.read(contactControllerProvider).isLoading, isFalse);
    });

    test('success: loading true during call, onSuccess with message', () async {
      final completer = Completer<Either<Exception, ContactResponseModel>>();
      when(() => usecase(any())).thenAnswer((_) => completer.future);
      String? ok;
      final future = submit(onSuccess: (m) => ok = m, onError: (_) {});
      await Future<void>.delayed(Duration.zero);
      expect(container.read(contactControllerProvider).isLoading, isTrue);
      completer.complete(Right(ContactResponseModel(message: 'sent')));
      await future;
      expect(ok, 'sent');
      expect(container.read(contactControllerProvider).isLoading, isFalse);
      final req =
          verify(() => usecase(captureAny())).captured.single
              as ContactRequestModel;
      expect(req.firstName, 'F');
      expect(req.lastName, 'L');
      expect(req.phoneNumber, '1');
      expect(req.message, 'M');
      expect(req.email, 'e@e.de');
    });

    test('success with null message uses default "success"', () async {
      when(
        () => usecase(any()),
      ).thenAnswer((_) async => Right(ContactResponseModel()));
      String? ok;
      await submit(onSuccess: (m) => ok = m, onError: (_) {});
      expect(ok, 'success');
    });

    test('failure calls onError and resets loading', () async {
      when(
        () => usecase(any()),
      ).thenAnswer((_) async => Left(Exception('bad')));
      String? err;
      await submit(onSuccess: (_) => fail('no'), onError: (m) => err = m);
      expect(err, contains('bad'));
      expect(container.read(contactControllerProvider).isLoading, isFalse);
    });

    test('thrown exception calls onError and resets loading', () async {
      when(() => usecase(any())).thenThrow(StateError('crash'));
      String? err;
      await submit(onSuccess: (_) => fail('no'), onError: (m) => err = m);
      expect(err, contains('crash'));
      expect(container.read(contactControllerProvider).isLoading, isFalse);
    });
  });
}
