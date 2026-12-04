import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/auth/data/models/register_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/change_password_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/email_change_confirm_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/email_change_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/forgot_password_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/guest_auth_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/guest_register_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/login_request_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/change_password_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/email_change_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/forgot_password_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/guest_auth_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/guest_register_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/login_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/register_response_model.dart';
import 'package:template_b/feat/auth/domain/usecases/change_password_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/email_change_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/guest_auth_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/guest_register_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/login_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/logout_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/register_usecase.dart';
import 'package:template_b/feat/auth/data/repositories/auth_repository_impl.dart';

import '../../../helpers/core_auth_helpers.dart';
import '../../../helpers/provider_container.dart';

class _FakeLogin extends Fake implements LoginRequestModel {}

class _FakeRegister extends Fake implements RegisterRequestModel {}

class _FakeForgot extends Fake implements ForgotPasswordRequestModel {}

class _FakeGuestAuth extends Fake implements GuestAuthRequestModel {}

class _FakeGuestRegister extends Fake implements GuestRegisterRequestModel {}

class _FakeChangePw extends Fake implements ChangePasswordRequestModel {}

class _FakeEmailChange extends Fake implements EmailChangeRequestModel {}

class _FakeEmailConfirm extends Fake
    implements EmailChangeConfirmRequestModel {}

void main() {
  late MockAuthRepository repo;
  final error = Exception('nope');

  setUpAll(() {
    registerFallbackValue(_FakeLogin());
    registerFallbackValue(_FakeRegister());
    registerFallbackValue(_FakeForgot());
    registerFallbackValue(_FakeGuestAuth());
    registerFallbackValue(_FakeGuestRegister());
    registerFallbackValue(_FakeChangePw());
    registerFallbackValue(_FakeEmailChange());
    registerFallbackValue(_FakeEmailConfirm());
  });

  setUp(() => repo = MockAuthRepository());

  test('LoginUseCase delegates and propagates both sides', () async {
    final res = LoginResponseModel(accessToken: 'a');
    when(() => repo.login(any())).thenAnswer((_) async => Right(res));
    final uc = LoginUseCase(repository: repo);
    final req = LoginRequestModel(username: 'u', password: 'p', deviceId: 'd');
    expect(await uc(req), Right<Exception, LoginResponseModel>(res));
    verify(() => repo.login(req)).called(1);

    when(() => repo.login(any())).thenAnswer((_) async => Left(error));
    expect(await uc(req), Left<Exception, LoginResponseModel>(error));
  });

  test('RegisterUseCase delegates', () async {
    when(
      () => repo.register(any()),
    ).thenAnswer((_) async => Right(RegisterResponseModel()));
    final uc = RegisterUseCase(repository: repo);
    final req = RegisterRequestModel(
      email: 'e',
      username: 'u',
      password: 'p',
      firstName: 'f',
      lastName: 'l',
    );
    expect((await uc(req)).isRight(), isTrue);
    verify(() => repo.register(req)).called(1);
    when(() => repo.register(any())).thenAnswer((_) async => Left(error));
    expect((await uc(req)).isLeft(), isTrue);
  });

  test('LogoutUseCase delegates', () async {
    when(() => repo.logout()).thenAnswer((_) async => const Right(null));
    final uc = LogoutUseCase(repository: repo);
    expect((await uc(const NoParams())).isRight(), isTrue);
    when(() => repo.logout()).thenAnswer((_) async => Left(error));
    expect((await uc(const NoParams())).isLeft(), isTrue);
  });

  test('ForgotPasswordUseCase delegates', () async {
    when(
      () => repo.forgotPassword(any()),
    ).thenAnswer((_) async => Right(ForgotPasswordResponseModel()));
    final uc = ForgotPasswordUseCase(repo);
    final req = ForgotPasswordRequestModel(username: 'u');
    expect((await uc(req)).isRight(), isTrue);
    verify(() => repo.forgotPassword(req)).called(1);
  });

  test('GuestAuthUseCase delegates', () async {
    when(
      () => repo.guestAuth(any()),
    ).thenAnswer((_) async => Right(GuestAuthResponseModel()));
    final uc = GuestAuthUseCase(repo);
    final req = GuestAuthRequestModel(deviceId: 'd');
    expect((await uc(req)).isRight(), isTrue);
    verify(() => repo.guestAuth(req)).called(1);
  });

  test('GuestRegisterUseCase delegates', () async {
    when(() => repo.guestRegister(any())).thenAnswer((_) async => Left(error));
    final uc = GuestRegisterUseCase(repo);
    final req = GuestRegisterRequestModel(
      guestUserId: 'g',
      email: 'e',
      password: 'p',
      username: 'u',
      firstName: 'f',
      lastName: 'l',
      tenantId: 't',
    );
    expect(await uc(req), Left<Exception, GuestRegisterResponseModel>(error));
    verify(() => repo.guestRegister(req)).called(1);
  });

  test('ChangePasswordUseCase delegates', () async {
    when(
      () => repo.changePassword(any()),
    ).thenAnswer((_) async => Right(ChangePasswordResponseModel()));
    final uc = ChangePasswordUseCase(repository: repo);
    final req = ChangePasswordRequestModel(
      currentPassword: 'a',
      newPassword: 'b',
    );
    expect((await uc(req)).isRight(), isTrue);
    verify(() => repo.changePassword(req)).called(1);
  });

  test('Request/ConfirmEmailChangeUseCase delegate', () async {
    when(
      () => repo.requestEmailChange(any()),
    ).thenAnswer((_) async => Right(EmailChangeResponseModel()));
    when(
      () => repo.confirmEmailChange(any()),
    ).thenAnswer((_) async => Left(error));
    final reqUc = RequestEmailChangeUseCase(repo);
    final confUc = ConfirmEmailChangeUseCase(repo);
    final r1 = EmailChangeRequestModel(newEmail: 'n');
    final r2 = EmailChangeConfirmRequestModel(otp: '1');
    expect((await reqUc(r1)).isRight(), isTrue);
    expect((await confUc(r2)).isLeft(), isTrue);
    verify(() => repo.requestEmailChange(r1)).called(1);
    verify(() => repo.confirmEmailChange(r2)).called(1);
  });

  test('use case providers wire the repository provider', () {
    final c = makeContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
    );
    expect(c.read(loginUseCaseProvider).repository, same(repo));
    expect(c.read(registerUseCaseProvider), isA<RegisterUseCase>());
    expect(c.read(logoutUseCaseProvider).repository, same(repo));
    expect(c.read(forgotPasswordUseCaseProvider), isA<ForgotPasswordUseCase>());
    expect(c.read(guestAuthUseCaseProvider), isA<GuestAuthUseCase>());
    expect(c.read(guestRegisterUseCaseProvider), isA<GuestRegisterUseCase>());
    expect(c.read(changePasswordUseCaseProvider), isA<ChangePasswordUseCase>());
    expect(
      c.read(requestEmailChangeUseCaseProvider),
      isA<RequestEmailChangeUseCase>(),
    );
    expect(
      c.read(confirmEmailChangeUseCaseProvider),
      isA<ConfirmEmailChangeUseCase>(),
    );
  });
}
