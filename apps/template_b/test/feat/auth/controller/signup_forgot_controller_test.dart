import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/controller/forgot_password_controller.dart';
import 'package:template_b/feat/auth/controller/signup_controller.dart';
import 'package:template_b/feat/auth/data/models/register_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/forgot_password_request_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/forgot_password_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/register_response_model.dart';
import 'package:template_b/feat/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/register_usecase.dart';

import '../../../helpers/provider_container.dart';

class MockRegisterUseCase extends Mock implements RegisterUseCase {}

class MockForgotUseCase extends Mock implements ForgotPasswordUseCase {}

class _FakeRegister extends Fake implements RegisterRequestModel {}

class _FakeForgot extends Fake implements ForgotPasswordRequestModel {}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeRegister());
    registerFallbackValue(_FakeForgot());
  });

  group('SignUpNotifier', () {
    late MockRegisterUseCase register;
    setUp(() => register = MockRegisterUseCase());

    ProviderContainer build() => makeContainer(
      overrides: [registerUseCaseProvider.overrideWithValue(register)],
    );

    Future<void> submit(ProviderContainer c) => c
        .read(signUpControllerProvider.notifier)
        .signUp(
          username: 'user',
          firstName: 'F',
          lastName: 'L',
          email: 'a@b.de',
          password: 'Pw1!',
          confirmPassword: 'Pw1!',
        );

    test('success: loadingDialog -> success with message', () async {
      when(
        () => register(any()),
      ).thenAnswer((_) async => Right(RegisterResponseModel(message: 'ok')));
      final c = build();
      final states = <StateEnum>[];
      c.listen(signUpControllerProvider, (_, n) => states.add(n.state));

      await submit(c);

      expect(states, [StateEnum.loadingDialog, StateEnum.success]);
      expect(c.read(signUpControllerProvider).message, 'ok');
      final req =
          verify(() => register(captureAny())).captured.single
              as RegisterRequestModel;
      expect(req.email, 'a@b.de');
      expect(req.username, 'user');
      expect(req.tenantId, isNull);
    });

    test('failure -> errorSnackBar', () async {
      when(
        () => register(any()),
      ).thenAnswer((_) async => Left(Exception('taken')));
      final c = build();
      await submit(c);
      final s = c.read(signUpControllerProvider);
      expect(s.state, StateEnum.errorSnackBar);
      expect(s.message, contains('taken'));
    });

    test('use case throwing is caught -> errorSnackBar', () async {
      when(() => register(any())).thenThrow(StateError('kaboom'));
      final c = build();
      await submit(c);
      final s = c.read(signUpControllerProvider);
      expect(s.state, StateEnum.errorSnackBar);
      expect(s.message, contains('kaboom'));
    });

    test('toggles, focus setters and reset', () {
      final c = build();
      final n = c.read(signUpControllerProvider.notifier);
      n.toggleShowPassword();
      n.toggleShowConfirmPassword();
      n.setUsernameFocused(true);
      n.setPasswordFocused(true);
      var s = c.read(signUpControllerProvider);
      expect(s.showPassword, isTrue);
      expect(s.showConfirmPassword, isTrue);
      expect(s.isUsernameFocused, isTrue);
      expect(s.isPasswordFocused, isTrue);
      n.setUsernameFocused(false);
      expect(c.read(signUpControllerProvider).isUsernameFocused, isFalse);
      n.reset();
      s = c.read(signUpControllerProvider);
      expect(s.showPassword, isFalse);
      expect(s.state, StateEnum.initial);
    });
  });

  group('ForgotPasswordNotifier', () {
    late MockForgotUseCase forgot;
    setUp(() => forgot = MockForgotUseCase());

    ProviderContainer build() => makeContainer(
      overrides: [forgotPasswordUseCaseProvider.overrideWithValue(forgot)],
    );

    test('success path', () async {
      when(() => forgot(any())).thenAnswer(
        (_) async => Right(ForgotPasswordResponseModel(message: 'sent')),
      );
      final c = build();
      final states = <StateEnum>[];
      c.listen(forgotPasswordControllerProvider, (_, n) => states.add(n.state));
      await c
          .read(forgotPasswordControllerProvider.notifier)
          .resetPassword(username: 'me');
      expect(states, [StateEnum.loadingDialog, StateEnum.success]);
      expect(c.read(forgotPasswordControllerProvider).message, 'sent');
      final req =
          verify(() => forgot(captureAny())).captured.single
              as ForgotPasswordRequestModel;
      expect(req.username, 'me');
    });

    test('failure path and reset', () async {
      when(() => forgot(any())).thenAnswer((_) async => Left(Exception('x')));
      final c = build();
      final n = c.read(forgotPasswordControllerProvider.notifier);
      await n.resetPassword(username: 'me');
      expect(
        c.read(forgotPasswordControllerProvider).state,
        StateEnum.errorSnackBar,
      );
      n.reset();
      expect(c.read(forgotPasswordControllerProvider).state, StateEnum.initial);
    });
  });
}
