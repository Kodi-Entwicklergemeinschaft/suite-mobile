import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/auth/controller/signin_controller.dart';
import 'package:template_b/feat/auth/data/models/request_model/guest_register_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/login_request_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/guest_register_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/login_response_model.dart';
import 'package:template_b/feat/auth/domain/usecases/guest_register_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/login_usecase.dart';

import '../../../helpers/core_auth_helpers.dart';
import '../../../helpers/provider_container.dart';

class MockLoginUseCase extends Mock implements LoginUseCase {}

class MockGuestRegisterUseCase extends Mock implements GuestRegisterUseCase {}

class _FakeLogin extends Fake implements LoginRequestModel {}

class _FakeGuestRegister extends Fake implements GuestRegisterRequestModel {}

void main() {
  late MockLoginUseCase login;
  late MockGuestRegisterUseCase guestRegister;

  setUpAll(() {
    registerFallbackValue(_FakeLogin());
    registerFallbackValue(_FakeGuestRegister());
  });

  setUp(() {
    login = MockLoginUseCase();
    guestRegister = MockGuestRegisterUseCase();
  });

  Future<ProviderContainer> build({bool loggedIn = false}) async {
    final prefs = await makeRealPrefs({
      StorageKeys.deviceId: 'dev-1',
      StorageKeys.authIsLoggedIn: loggedIn,
    });
    return makeContainer(
      overrides: [
        preferenceManagerProvider.overrideWithValue(prefs),
        loginUseCaseProvider.overrideWithValue(login),
        guestRegisterUseCaseProvider.overrideWithValue(guestRegister),
      ],
    );
  }

  test('initial state', () async {
    final c = await build();
    final s = c.read(signInControllerProvider);
    expect(s.state, StateEnum.initial);
    expect(s.showPassword, isFalse);
  });

  test(
    'signIn success: loadingDialog -> success, auth state logged in',
    () async {
      final c = await build();
      when(
        () => login(any()),
      ).thenAnswer((_) async => Right(LoginResponseModel(message: 'welcome')));
      final states = <StateEnum>[];
      c.listen(
        signInControllerProvider,
        (_, n) => states.add(n.state),
        fireImmediately: false,
      );

      expect(c.read(authStateProvider), isFalse);
      await c
          .read(signInControllerProvider.notifier)
          .signIn(usernameOrEmail: 'me', password: 'pw');

      expect(states, [StateEnum.loadingDialog, StateEnum.success]);
      final s = c.read(signInControllerProvider);
      expect(s.message, 'welcome');
      expect(s.isSuccess, isTrue);
      expect(c.read(authStateProvider), isTrue);

      final captured =
          verify(() => login(captureAny())).captured.single
              as LoginRequestModel;
      expect(captured.username, 'me');
      expect(captured.password, 'pw');
      expect(captured.deviceId, 'dev-1');
    },
  );

  test('signIn failure: errorSnackBar with message, auth unchanged', () async {
    final c = await build();
    when(() => login(any())).thenAnswer((_) async => Left(Exception('bad')));
    await c
        .read(signInControllerProvider.notifier)
        .signIn(usernameOrEmail: 'me', password: 'pw');
    final s = c.read(signInControllerProvider);
    expect(s.state, StateEnum.errorSnackBar);
    expect(s.hasError, isTrue);
    expect(s.message, contains('bad'));
    expect(c.read(authStateProvider), isFalse);
  });

  test('guestRegister success uses response message or fallback', () async {
    final c = await build();
    when(() => guestRegister(any())).thenAnswer(
      (_) async => Right(GuestRegisterResponseModel(message: 'verify')),
    );
    final n = c.read(signInControllerProvider.notifier);
    await n.guestRegister(
      guestUserId: 'g',
      email: 'e',
      password: 'p',
      username: 'u',
      firstName: 'f',
      lastName: 'l',
      tenantId: 't',
    );
    expect(c.read(signInControllerProvider).state, StateEnum.success);
    expect(c.read(signInControllerProvider).message, 'verify');

    when(
      () => guestRegister(any()),
    ).thenAnswer((_) async => Right(GuestRegisterResponseModel()));
    await n.guestRegister(
      guestUserId: 'g',
      email: 'e',
      password: 'p',
      username: 'u',
      firstName: 'f',
      lastName: 'l',
      tenantId: 't',
    );
    expect(
      c.read(signInControllerProvider).message,
      'Registration successful. Please verify your email.',
    );
  });

  test('guestRegister failure -> errorSnackBar', () async {
    final c = await build();
    when(
      () => guestRegister(any()),
    ).thenAnswer((_) async => Left(Exception('dup')));
    await c
        .read(signInControllerProvider.notifier)
        .guestRegister(
          guestUserId: 'g',
          email: 'e',
          password: 'p',
          username: 'u',
          firstName: 'f',
          lastName: 'l',
          tenantId: 't',
        );
    final s = c.read(signInControllerProvider);
    expect(s.state, StateEnum.errorSnackBar);
    expect(s.message, contains('dup'));
  });

  test('toggleShowPassword and reset', () async {
    final c = await build();
    final n = c.read(signInControllerProvider.notifier);
    n.toggleShowPassword();
    expect(c.read(signInControllerProvider).showPassword, isTrue);
    n.toggleShowPassword();
    expect(c.read(signInControllerProvider).showPassword, isFalse);
    n.toggleShowPassword();
    n.reset();
    expect(c.read(signInControllerProvider).showPassword, isFalse);
    expect(c.read(signInControllerProvider).state, StateEnum.initial);
  });
}
