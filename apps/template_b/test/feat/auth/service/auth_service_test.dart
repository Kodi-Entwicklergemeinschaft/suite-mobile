import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/feat/auth/data/models/register_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/change_password_request_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/change_password_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/email_change_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/forgot_password_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/guest_auth_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/guest_register_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/login_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/register_response_model.dart';
import 'package:template_b/feat/auth/service/auth_service.dart';

import '../../../helpers/core_auth_helpers.dart';
import '../../../helpers/mocks.dart';

void main() {
  late MockApiHelper api;
  late MockSecurePreferences secure;
  late AppPreferenceManager prefs;
  late AuthService service;

  setUp(() async {
    api = MockApiHelper();
    secure = MockSecurePreferences();
    prefs = await makeRealPrefs();
    when(() => secure.setString(any(), any())).thenAnswer((_) async {});
    when(() => secure.remove(any())).thenAnswer((_) async {});
    service = AuthService(
      apiHelper: api,
      secureStorage: secure,
      sharedPreferences: prefs,
    );
  });

  final error = Exception('boom');

  Future<void> expectPost<T extends BaseModel>({
    required String path,
    required T response,
    required Future<Either<Exception, dynamic>> Function() call,
    Map<String, dynamic>? body,
  }) async {
    when(
      () => api.postRequest<T>(
        path: any(named: 'path'),
        body: any(named: 'body'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(response));
    final result = await call();
    expect(result.isRight(), isTrue);
    verify(
      () => api.postRequest<T>(
        path: path,
        body: body ?? any(named: 'body'),
        create: any(named: 'create'),
      ),
    ).called(1);
  }

  group('API calls', () {
    test('register posts request json and returns Right', () async {
      final req = RegisterRequestModel(
        email: 'e',
        username: 'u',
        password: 'p',
        firstName: 'f',
        lastName: 'l',
      );
      await expectPost<RegisterResponseModel>(
        path: ApiEndpoints.authRegister,
        response: RegisterResponseModel(message: 'ok'),
        body: req.toJson(),
        call: () => service.register(req),
      );
    });

    test('register propagates Left', () async {
      when(
        () => api.postRequest<RegisterResponseModel>(
          path: any(named: 'path'),
          body: any(named: 'body'),
          create: any(named: 'create'),
        ),
      ).thenAnswer((_) async => Left(error));
      final r = await service.register(
        RegisterRequestModel(
          email: 'e',
          username: 'u',
          password: 'p',
          firstName: 'f',
          lastName: 'l',
        ),
      );
      expect(r, Left<Exception, RegisterResponseModel>(error));
    });

    test('login posts credentials to login endpoint', () async {
      await expectPost<LoginResponseModel>(
        path: ApiEndpoints.authLogin,
        response: LoginResponseModel(accessToken: 'a'),
        body: {'username': 'u'},
        call: () => service.login({'username': 'u'}),
      );
    });

    test('login propagates Left', () async {
      when(
        () => api.postRequest<LoginResponseModel>(
          path: any(named: 'path'),
          body: any(named: 'body'),
          create: any(named: 'create'),
        ),
      ).thenAnswer((_) async => Left(error));
      expect((await service.login({})).isLeft(), isTrue);
    });

    test('logout posts empty body and maps to Right(null)', () async {
      await expectPost<LoginResponseModel>(
        path: ApiEndpoints.authLogout,
        response: LoginResponseModel(),
        body: {},
        call: () => service.logout(),
      );
    });

    test('logout propagates Left', () async {
      when(
        () => api.postRequest<LoginResponseModel>(
          path: any(named: 'path'),
          body: any(named: 'body'),
          create: any(named: 'create'),
        ),
      ).thenAnswer((_) async => Left(error));
      final r = await service.logout();
      expect(r.isLeft(), isTrue);
    });

    test('forgotPassword', () async {
      await expectPost<ForgotPasswordResponseModel>(
        path: ApiEndpoints.authPasswordReset,
        response: ForgotPasswordResponseModel(),
        body: {'username': 'u'},
        call: () => service.forgotPassword({'username': 'u'}),
      );
    });

    test('guestAuth', () async {
      await expectPost<GuestAuthResponseModel>(
        path: ApiEndpoints.authGuestLogin,
        response: GuestAuthResponseModel(),
        body: {'deviceId': 'd'},
        call: () => service.guestAuth({'deviceId': 'd'}),
      );
    });

    test('guestRegister', () async {
      await expectPost<GuestRegisterResponseModel>(
        path: ApiEndpoints.authGuestRegister,
        response: GuestRegisterResponseModel(),
        body: {'a': 1},
        call: () => service.guestRegister({'a': 1}),
      );
    });

    test('changePassword sends request json', () async {
      await expectPost<ChangePasswordResponseModel>(
        path: ApiEndpoints.authChangePassword,
        response: ChangePasswordResponseModel(),
        body: {'currentPassword': 'a', 'newPassword': 'b'},
        call: () => service.changePassword(
          ChangePasswordRequestModel(currentPassword: 'a', newPassword: 'b'),
        ),
      );
    });

    test(
      'requestEmailChange / confirmEmailChange use their endpoints',
      () async {
        await expectPost<EmailChangeResponseModel>(
          path: ApiEndpoints.emailChangeRequest,
          response: EmailChangeResponseModel(),
          body: {'newEmail': 'n'},
          call: () => service.requestEmailChange({'newEmail': 'n'}),
        );
        await expectPost<EmailChangeResponseModel>(
          path: ApiEndpoints.emailChangeConfirm,
          response: EmailChangeResponseModel(),
          body: {'otp': '1'},
          call: () => service.confirmEmailChange({'otp': '1'}),
        );
      },
    );

    test('create factories build the right model type', () async {
      CreateModel? captured;
      when(
        () => api.postRequest<LoginResponseModel>(
          path: any(named: 'path'),
          body: any(named: 'body'),
          create: any(named: 'create'),
        ),
      ).thenAnswer((inv) async {
        captured = inv.namedArguments[#create] as CreateModel?;
        return Right(LoginResponseModel());
      });
      await service.login({});
      expect(captured!(), isA<LoginResponseModel>());
    });
  });

  group('saveTokens', () {
    test(
      'real user role stores tokens, role, admin flag and logged-in',
      () async {
        await service.saveTokens(
          accessToken: 'a',
          refreshToken: 'r',
          expiresIn: 900,
          role: UserRole.cityAdmin,
          userId: 'u1',
          isGuest: false,
        );
        verify(
          () => secure.setString(StorageKeys.authAccessToken, 'a'),
        ).called(1);
        verify(
          () => secure.setString(StorageKeys.authRefreshToken, 'r'),
        ).called(1);
        expect(prefs.getStringOrNull(StorageKeys.authExpiresIn), '900');
        expect(prefs.getStringOrNull(StorageKeys.authRole), 'city_admin');
        expect(prefs.getStringOrNull(StorageKeys.authUserId), 'u1');
        expect(prefs.getBool(StorageKeys.authIsAdmin), isTrue);
        expect(prefs.getBool(StorageKeys.authIsLoggedIn), isTrue);
      },
    );

    test('citizen is not admin', () async {
      await service.saveTokens(
        accessToken: 'a',
        refreshToken: 'r',
        expiresIn: 1,
        role: UserRole.citizen,
      );
      expect(prefs.getBool(StorageKeys.authIsAdmin), isFalse);
      expect(prefs.getBool(StorageKeys.authIsLoggedIn), isTrue);
    });

    test('guest role does not mark logged in', () async {
      await service.saveTokens(
        accessToken: 'a',
        refreshToken: 'r',
        expiresIn: 1,
        role: UserRole.guest,
      );
      expect(prefs.getStringOrNull(StorageKeys.authRole), 'guest');
      expect(prefs.getBool(StorageKeys.authIsLoggedIn), isFalse);
    });

    test('no role: skips role/logged-in; empty userId is not stored', () async {
      await service.saveTokens(
        accessToken: 'a',
        refreshToken: 'r',
        expiresIn: 5,
        userId: '',
      );
      expect(prefs.getStringOrNull(StorageKeys.authRole), isNull);
      expect(prefs.getStringOrNull(StorageKeys.authUserId), isNull);
      expect(prefs.getBool(StorageKeys.authIsLoggedIn), isFalse);
    });
  });

  group('token accessors', () {
    test('updateAccessToken stores token and expiry (default 3600)', () async {
      await service.updateAccessToken('new', null);
      verify(
        () => secure.setString(StorageKeys.authAccessToken, 'new'),
      ).called(1);
      expect(await service.getExpiresIn(), 3600);
      await service.updateAccessToken('new', 10);
      expect(await service.getExpiresIn(), 10);
    });

    test('getAccessToken / getRefreshToken read secure storage', () async {
      when(
        () => secure.getString(StorageKeys.authAccessToken),
      ).thenAnswer((_) async => 'a');
      when(
        () => secure.getString(StorageKeys.authRefreshToken),
      ).thenAnswer((_) async => 'r');
      expect(await service.getAccessToken(), 'a');
      expect(await service.getRefreshToken(), 'r');
    });

    test('getExpiresIn null when missing or non-numeric', () async {
      expect(await service.getExpiresIn(), isNull);
      await prefs.saveString(StorageKeys.authExpiresIn, 'abc');
      expect(await service.getExpiresIn(), isNull);
    });

    test('isAuthenticated requires both tokens', () async {
      when(
        () => secure.getString(StorageKeys.authAccessToken),
      ).thenAnswer((_) async => 'a');
      when(
        () => secure.getString(StorageKeys.authRefreshToken),
      ).thenAnswer((_) async => null);
      expect(await service.isAuthenticated(), isFalse);
      when(
        () => secure.getString(StorageKeys.authRefreshToken),
      ).thenAnswer((_) async => 'r');
      expect(await service.isAuthenticated(), isTrue);
    });

    test('isLoggedIn reads prefs flag', () async {
      expect(await service.isLoggedIn(), isFalse);
      await prefs.saveBool(StorageKeys.authIsLoggedIn, true);
      expect(await service.isLoggedIn(), isTrue);
    });
  });

  test('clearTokens wipes secure + shared auth data and logs out', () async {
    await prefs.saveString(StorageKeys.authRole, 'citizen');
    await prefs.saveString(StorageKeys.authUserId, 'u');
    await prefs.saveString(StorageKeys.authExpiresIn, '9');
    await prefs.saveBool(StorageKeys.authIsAdmin, true);
    await prefs.saveBool(StorageKeys.authIsLoggedIn, true);
    await prefs.saveString(StorageKeys.defectReportLastSelectedLocation, 'x');

    await service.clearTokens();

    verify(() => secure.remove(StorageKeys.authAccessToken)).called(1);
    verify(() => secure.remove(StorageKeys.authRefreshToken)).called(1);
    expect(prefs.getStringOrNull(StorageKeys.authRole), isNull);
    expect(prefs.getStringOrNull(StorageKeys.authUserId), isNull);
    expect(prefs.getStringOrNull(StorageKeys.authExpiresIn), isNull);
    expect(prefs.getBool(StorageKeys.authIsAdmin), isFalse);
    expect(prefs.getBool(StorageKeys.authIsLoggedIn), isFalse);
    expect(
      prefs.getStringOrNull(StorageKeys.defectReportLastSelectedLocation),
      isNull,
    );
  });
}
