import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/auth/data/models/register_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/change_password_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/email_change_confirm_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/email_change_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/forgot_password_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/guest_auth_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/guest_register_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/login_request_model.dart';
import 'package:template_b/feat/auth/data/models/request_model/refresh_token_request_model.dart';

void main() {
  test('LoginRequestModel.toJson', () {
    expect(
      LoginRequestModel(username: 'u', password: 'p', deviceId: 'd').toJson(),
      {'username': 'u', 'password': 'p', 'deviceId': 'd'},
    );
  });

  group('RegisterRequestModel.toJson', () {
    RegisterRequestModel make({String? tenantId}) => RegisterRequestModel(
      email: 'a@b.de',
      username: 'user',
      password: 'Pw1!',
      firstName: 'F',
      lastName: 'L',
      tenantId: tenantId,
    );

    test('omits tenantId when null or empty', () {
      expect(make().toJson().containsKey('tenantId'), isFalse);
      expect(make(tenantId: '').toJson().containsKey('tenantId'), isFalse);
    });

    test('includes tenantId when provided', () {
      final json = make(tenantId: 't-1').toJson();
      expect(json['tenantId'], 't-1');
      expect(json['email'], 'a@b.de');
      expect(json['firstName'], 'F');
      expect(json['lastName'], 'L');
      expect(json['username'], 'user');
      expect(json['password'], 'Pw1!');
    });
  });

  test('GuestRegisterRequestModel.toJson contains all fields', () {
    final json = GuestRegisterRequestModel(
      guestUserId: 'g',
      email: 'e',
      password: 'p',
      username: 'u',
      firstName: 'f',
      lastName: 'l',
      tenantId: 't',
    ).toJson();
    expect(json, {
      'guestUserId': 'g',
      'email': 'e',
      'password': 'p',
      'username': 'u',
      'firstName': 'f',
      'lastName': 'l',
      'tenantId': 't',
    });
  });

  test('simple request models serialise their fields', () {
    expect(GuestAuthRequestModel(deviceId: 'd').toJson(), {'deviceId': 'd'});
    expect(ForgotPasswordRequestModel(username: 'u').toJson(), {
      'username': 'u',
    });
    expect(RefreshTokenRequestModel(refreshToken: 'r').toJson(), {
      'refreshToken': 'r',
    });
    expect(EmailChangeRequestModel(newEmail: 'n@x.de').toJson(), {
      'newEmail': 'n@x.de',
    });
    expect(EmailChangeConfirmRequestModel(otp: '123456').toJson(), {
      'otp': '123456',
    });
    expect(
      ChangePasswordRequestModel(
        currentPassword: 'a',
        newPassword: 'b',
      ).toJson(),
      {'currentPassword': 'a', 'newPassword': 'b'},
    );
  });
}
