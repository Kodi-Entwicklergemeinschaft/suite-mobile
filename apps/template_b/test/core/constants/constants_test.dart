import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/constants/action_constant.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/core/constants/home_screen_constant.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/core/feature_flags.dart';

void main() {
  group('StateEnum', () {
    test('isLoading true only for loading and loadingDialog', () {
      for (final s in StateEnum.values) {
        final expected = s == StateEnum.loading || s == StateEnum.loadingDialog;
        expect(s.isLoading, expected, reason: s.name);
      }
    });
  });

  group('UserRole', () {
    test('fromValue resolves every role slug', () {
      for (final role in UserRole.values) {
        expect(UserRole.fromValue(role.value), role);
      }
    });

    test('fromValue falls back to guest for unknown/empty values', () {
      expect(UserRole.fromValue('nonsense'), UserRole.guest);
      expect(UserRole.fromValue(''), UserRole.guest);
      expect(UserRole.fromValue('CITIZEN'), UserRole.guest);
    });

    test('isAdmin only for the three admin roles', () {
      final admins = {
        UserRole.superAdmin,
        UserRole.superCityAdmin,
        UserRole.cityAdmin,
      };
      for (final role in UserRole.values) {
        expect(role.isAdmin, admins.contains(role), reason: role.name);
      }
    });

    test('toString returns backend slug', () {
      expect(UserRole.superCityAdmin.toString(), 'super_city_admin');
      expect('${UserRole.citizen}', 'citizen');
    });
  });

  group('ActionConstant', () {
    test('fromName resolves known names', () {
      expect(ActionConstant.fromName('url_webview'), ActionConstant.urlWebview);
      expect(ActionConstant.fromName('linkhub'), ActionConstant.linkHub);
      expect(ActionConstant.fromName('service_hub'), ActionConstant.serviceHub);
    });

    test('fromName returns null for unknown or null', () {
      expect(ActionConstant.fromName('nope'), isNull);
      expect(ActionConstant.fromName(null), isNull);
    });
  });

  group('HomeScreenConstant', () {
    test('fromValue resolves known values', () {
      expect(
        HomeScreenConstant.fromValue('quick_actions'),
        HomeScreenConstant.quickActions,
      );
      for (final c in HomeScreenConstant.values) {
        expect(HomeScreenConstant.fromValue(c.value), c);
      }
    });

    test('fromValue returns null for unknown or null', () {
      expect(HomeScreenConstant.fromValue('x'), isNull);
      expect(HomeScreenConstant.fromValue(null), isNull);
    });
  });

  group('StorageKeys', () {
    test('auth keys keep their literal values', () {
      expect(StorageKeys.authAccessToken, 'auth_access_token');
      expect(StorageKeys.authRefreshToken, 'auth_refresh_token');
      expect(StorageKeys.authIsLoggedIn, 'auth_is_logged_in');
      expect(StorageKeys.authIsAdmin, 'auth_is_admin');
      expect(StorageKeys.deviceId, 'device_id');
    });

    test('cross-package keys are stable', () {
      expect(StorageKeys.notificationsEnabled, 'notifications_enabled');
    });
  });

  group('ApiEndpoints', () {
    test('auth endpoints are rooted under /api/auth', () {
      expect(ApiEndpoints.authLogin, '/api/auth/login');
      expect(ApiEndpoints.authRegister, '/api/auth/register');
      expect(ApiEndpoints.authLogout, '/api/auth/logout');
      expect(ApiEndpoints.authGuestLogin, '/api/auth/guest');
      expect(ApiEndpoints.authGuestRegister, '/api/auth/guest/register');
      expect(
        ApiEndpoints.authPasswordReset,
        '/api/auth/password-reset/request',
      );
    });

    test('all key endpoints start with /api', () {
      for (final e in [
        ApiEndpoints.themeConfig,
        ApiEndpoints.profileGet,
        ApiEndpoints.homeConfig,
        ApiEndpoints.serviceConfig,
        ApiEndpoints.analyticsConfig,
        ApiEndpoints.emailChangeRequest,
        ApiEndpoints.emailChangeConfirm,
      ]) {
        expect(e, startsWith('/api/'));
      }
    });
  });

  group('feature flags', () {
    test('notifications flag is a compile-time bool', () {
      expect(isNotificationEnabled, isA<bool>());
    });
  });
}
