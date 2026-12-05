import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/change_password_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/email_change_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/forgot_password_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/guest_auth_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/guest_register_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/login_response_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/register_response_model.dart';

void main() {
  final envelope = <String, dynamic>{
    'success': true,
    'message': 'ok',
    'timestamp': '2026-01-01T00:00:00Z',
    'path': '/x',
    'statusCode': 200,
  };

  group('LoginResponseModel', () {
    test('parses wrapped data envelope', () {
      final m = LoginResponseModel().fromJson({
        'success': true,
        'message': 'hi',
        'statusCode': 200,
        'data': {
          'accessToken': 'a',
          'refreshToken': 'r',
          'expiresIn': 900,
          'user': {'id': 'u1', 'email': 'e@x.de', 'role': 'city_admin'},
        },
      });
      expect(m.accessToken, 'a');
      expect(m.refreshToken, 'r');
      expect(m.expiresIn, 900);
      expect(m.user?.id, 'u1');
      expect(m.user?.email, 'e@x.de');
      expect(m.user?.role, UserRole.cityAdmin);
      expect(m.success, isTrue);
      expect(m.message, 'hi');
      // statusCode is stringified
      expect(m.statusCode, '200');
    });

    test('parses flat (unwrapped) payload', () {
      final m = LoginResponseModel().fromJson({
        'accessToken': 'a',
        'refreshToken': 'r',
        'expiresIn': 1,
      });
      expect(m.accessToken, 'a');
      expect(m.user, isNull);
    });

    test('empty json yields all-null model', () {
      final m = LoginResponseModel().fromJson({});
      expect(m.accessToken, isNull);
      expect(m.refreshToken, isNull);
      expect(m.expiresIn, isNull);
      expect(m.user, isNull);
      expect(m.statusCode, isNull);
    });

    test('unknown user role falls back to guest', () {
      final m = LoginResponseModel().fromJson({
        'data': {
          'user': {'role': 'wizard'},
        },
      });
      expect(m.user?.role, UserRole.guest);
    });

    test('wrong typed field throws TypeError', () {
      expect(
        () => LoginResponseModel().fromJson({
          'data': {'accessToken': 123},
        }),
        throwsA(isA<TypeError>()),
      );
    });

    test('toJson / copyWith', () {
      final m = LoginResponseModel(
        accessToken: 'a',
        user: UserModel(id: '1', email: 'e', role: UserRole.citizen),
      );
      final json = m.toJson();
      expect(json['accessToken'], 'a');
      expect((json['user'] as Map)['role'], 'citizen');

      final c = m.copyWith(accessToken: 'b');
      expect(c.accessToken, 'b');
      expect(c.user?.id, '1');
    });

    test('UserModel null role serialises to null; copyWith keeps values', () {
      final u = UserModel(id: '1');
      expect(u.toJson()['role'], isNull);
      expect(u.copyWith(email: 'x').id, '1');
      expect(u.copyWith(role: UserRole.editor).role, UserRole.editor);
    });
  });

  group('GuestAuthResponseModel', () {
    test('parses wrapped data', () {
      final m = GuestAuthResponseModel().fromJson({
        'data': {
          'id': 'g',
          'role': 'guest',
          'deviceId': 'd',
          'accessToken': 'a',
          'refreshToken': 'r',
          'expiresIn': 60,
        },
      });
      expect(m.id, 'g');
      expect(m.role, UserRole.guest);
      expect(m.deviceId, 'd');
      expect(m.expiresIn, 60);
    });

    test('parses flat data, missing role -> null', () {
      final m = GuestAuthResponseModel().fromJson({'accessToken': 'a'});
      expect(m.accessToken, 'a');
      expect(m.role, isNull);
    });

    test('toJson and copyWith', () {
      final m = GuestAuthResponseModel(role: UserRole.guest, id: 'x');
      expect(m.toJson()['role'], 'guest');
      expect(m.copyWith(id: 'y').id, 'y');
      expect(m.copyWith(id: 'y').role, UserRole.guest);
    });
  });

  group('envelope-only response models', () {
    test('ChangePasswordResponseModel', () {
      final m = ChangePasswordResponseModel().fromJson(envelope);
      expect(m.success, isTrue);
      expect(m.message, 'ok');
      expect(m.statusCode, 200);
      expect(m.toJson(), envelope);
      expect(m.copyWith(message: 'x').message, 'x');
      expect(m.copyWith(message: 'x').path, '/x');
      expect(ChangePasswordResponseModel().fromJson({}).message, isNull);
    });

    test('EmailChangeResponseModel', () {
      final m = EmailChangeResponseModel().fromJson(envelope);
      expect(m.success, isTrue);
      expect(m.toJson()['timestamp'], '2026-01-01T00:00:00Z');
      expect(m.copyWith(statusCode: 201).statusCode, 201);
      expect(EmailChangeResponseModel().fromJson({}).success, isNull);
    });

    test('ForgotPasswordResponseModel', () {
      final m = ForgotPasswordResponseModel().fromJson(envelope);
      expect(m.message, 'ok');
      expect(m.copyWith(success: false).success, isFalse);
      expect(ForgotPasswordResponseModel().fromJson({}).path, isNull);
    });

    test('wrong types throw TypeError', () {
      expect(
        () => ForgotPasswordResponseModel().fromJson({'success': 'yes'}),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => EmailChangeResponseModel().fromJson({'statusCode': '200'}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('RegisterResponseModel / GuestRegisterResponseModel', () {
    final json = {
      ...envelope,
      'data': {'id': '1'},
    };

    test('RegisterResponseModel parses data map', () {
      final m = RegisterResponseModel().fromJson(json);
      expect(m.data, {'id': '1'});
      expect(m.message, 'ok');
      expect(m.toJson()['data'], {'id': '1'});
      expect(m.copyWith(message: 'n').data, {'id': '1'});
      expect(RegisterResponseModel().fromJson({}).data, isNull);
    });

    test('GuestRegisterResponseModel parses data map', () {
      final m = GuestRegisterResponseModel().fromJson(json);
      expect(m.data, {'id': '1'});
      expect(m.statusCode, 200);
      expect(m.copyWith(path: '/y').path, '/y');
      expect(GuestRegisterResponseModel().fromJson({}).data, isNull);
    });

    test('non-map data throws TypeError', () {
      expect(
        () => RegisterResponseModel().fromJson({'data': 'str'}),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
