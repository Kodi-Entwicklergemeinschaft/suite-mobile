import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/common_enums.dart';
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
import 'package:template_b/feat/auth/data/repositories/auth_repository_impl.dart';

import '../../../../helpers/core_auth_helpers.dart';

void main() {
  late MockAuthService service;
  late AuthRepositoryImpl repo;
  final error = Exception('fail');

  setUp(() {
    service = MockAuthService();
    repo = AuthRepositoryImpl(service);
    when(
      () => service.saveTokens(
        accessToken: any(named: 'accessToken'),
        refreshToken: any(named: 'refreshToken'),
        expiresIn: any(named: 'expiresIn'),
        role: any(named: 'role'),
        userId: any(named: 'userId'),
        isGuest: any(named: 'isGuest'),
      ),
    ).thenAnswer((_) async {});
  });

  final loginReq = LoginRequestModel(
    username: 'u',
    password: 'p',
    deviceId: 'd',
  );

  group('login', () {
    test('saves tokens with backend role and user id on success', () async {
      final response = LoginResponseModel(
        accessToken: 'a',
        refreshToken: 'r',
        expiresIn: 900,
        user: UserModel(id: 'u1', role: UserRole.superAdmin),
      );
      when(
        () => service.login(loginReq.toJson()),
      ).thenAnswer((_) async => Right(response));

      final result = await repo.login(loginReq);

      expect(result, Right<Exception, LoginResponseModel>(response));
      verify(
        () => service.saveTokens(
          accessToken: 'a',
          refreshToken: 'r',
          expiresIn: 900,
          role: UserRole.superAdmin,
          userId: 'u1',
        ),
      ).called(1);
    });

    test('uses defaults when response lacks tokens/role', () async {
      when(
        () => service.login(any()),
      ).thenAnswer((_) async => Right(LoginResponseModel()));
      await repo.login(loginReq);
      verify(
        () => service.saveTokens(
          accessToken: '',
          refreshToken: '',
          expiresIn: 3600,
          role: UserRole.citizen,
          userId: null,
        ),
      ).called(1);
    });

    test('Left is returned and nothing is saved', () async {
      when(() => service.login(any())).thenAnswer((_) async => Left(error));
      final result = await repo.login(loginReq);
      expect(result, Left<Exception, LoginResponseModel>(error));
      verifyNever(
        () => service.saveTokens(
          accessToken: any(named: 'accessToken'),
          refreshToken: any(named: 'refreshToken'),
          expiresIn: any(named: 'expiresIn'),
          role: any(named: 'role'),
          userId: any(named: 'userId'),
        ),
      );
    });
  });

  group('guestAuth', () {
    test('saves tokens with guest role', () async {
      final response = GuestAuthResponseModel(
        accessToken: 'ga',
        refreshToken: 'gr',
        expiresIn: 60,
      );
      when(
        () => service.guestAuth({'deviceId': 'd'}),
      ).thenAnswer((_) async => Right(response));

      final r = await repo.guestAuth(GuestAuthRequestModel(deviceId: 'd'));

      expect(r.isRight(), isTrue);
      verify(
        () => service.saveTokens(
          accessToken: 'ga',
          refreshToken: 'gr',
          expiresIn: 60,
          role: UserRole.guest,
        ),
      ).called(1);
    });

    test('Left propagates without saving', () async {
      when(() => service.guestAuth(any())).thenAnswer((_) async => Left(error));
      final r = await repo.guestAuth(GuestAuthRequestModel(deviceId: 'd'));
      expect(r.isLeft(), isTrue);
      verifyNever(
        () => service.saveTokens(
          accessToken: any(named: 'accessToken'),
          refreshToken: any(named: 'refreshToken'),
          expiresIn: any(named: 'expiresIn'),
          role: any(named: 'role'),
        ),
      );
    });
  });

  group('logout', () {
    test('clears tokens only when API logout succeeds', () async {
      when(() => service.logout()).thenAnswer((_) async => const Right(null));
      when(() => service.clearTokens()).thenAnswer((_) async {});
      final r = await repo.logout();
      expect(r.isRight(), isTrue);
      verify(() => service.clearTokens()).called(1);
    });

    test('keeps tokens when API logout fails', () async {
      when(() => service.logout()).thenAnswer((_) async => Left(error));
      final r = await repo.logout();
      expect(r, Left<Exception, void>(error));
      verifyNever(() => service.clearTokens());
    });
  });

  group('delegation', () {
    test('register', () async {
      final req = RegisterRequestModel(
        email: 'e',
        username: 'u',
        password: 'p',
        firstName: 'f',
        lastName: 'l',
      );
      final res = RegisterResponseModel(message: 'm');
      when(() => service.register(req)).thenAnswer((_) async => Right(res));
      expect(
        await repo.register(req),
        Right<Exception, RegisterResponseModel>(res),
      );
    });

    test('forgotPassword passes json and propagates Left', () async {
      when(
        () => service.forgotPassword({'username': 'u'}),
      ).thenAnswer((_) async => Left(error));
      final r = await repo.forgotPassword(
        ForgotPasswordRequestModel(username: 'u'),
      );
      expect(r, Left<Exception, ForgotPasswordResponseModel>(error));
    });

    test('guestRegister passes json', () async {
      final req = GuestRegisterRequestModel(
        guestUserId: 'g',
        email: 'e',
        password: 'p',
        username: 'u',
        firstName: 'f',
        lastName: 'l',
        tenantId: 't',
      );
      when(
        () => service.guestRegister(req.toJson()),
      ).thenAnswer((_) async => Right(GuestRegisterResponseModel()));
      expect((await repo.guestRegister(req)).isRight(), isTrue);
      verify(() => service.guestRegister(req.toJson())).called(1);
    });

    test('changePassword passes model', () async {
      final req = ChangePasswordRequestModel(
        currentPassword: 'a',
        newPassword: 'b',
      );
      when(
        () => service.changePassword(req),
      ).thenAnswer((_) async => Right(ChangePasswordResponseModel()));
      expect((await repo.changePassword(req)).isRight(), isTrue);
    });

    test('requestEmailChange / confirmEmailChange pass json', () async {
      when(
        () => service.requestEmailChange({'newEmail': 'n'}),
      ).thenAnswer((_) async => Right(EmailChangeResponseModel()));
      when(
        () => service.confirmEmailChange({'otp': '1'}),
      ).thenAnswer((_) async => Left(error));
      expect(
        (await repo.requestEmailChange(
          EmailChangeRequestModel(newEmail: 'n'),
        )).isRight(),
        isTrue,
      );
      expect(
        (await repo.confirmEmailChange(
          EmailChangeConfirmRequestModel(otp: '1'),
        )).isLeft(),
        isTrue,
      );
    });
  });
}
