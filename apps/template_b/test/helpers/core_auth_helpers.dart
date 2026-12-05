import 'package:mocktail/mocktail.dart';
import 'package:preference_manager/secure_preferences.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/feat/auth/domain/repositories/auth_repository.dart';
import 'package:template_b/feat/auth/service/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockSecurePreferences extends Mock implements SecurePreferences {}

class MockAppPreferenceManager extends Mock implements AppPreferenceManager {}

class MockAuthService extends Mock implements AuthService {}

class MockAuthRepository extends Mock implements AuthRepository {}

/// Real [AppPreferenceManager] backed by in-memory SharedPreferences.
Future<AppPreferenceManager> makeRealPrefs([
  Map<String, Object> initial = const {},
]) async {
  SharedPreferences.setMockInitialValues(initial);
  return AppPreferenceManager(await SharedPreferences.getInstance());
}
