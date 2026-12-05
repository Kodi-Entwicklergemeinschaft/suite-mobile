import 'package:mocktail/mocktail.dart';
import 'package:common_components/common_components.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAnalyticsService extends Mock implements AnalyticsService {}

/// Real [AppPreferenceManager] backed by in-memory mock SharedPreferences.
Future<AppPreferenceManager> makeFakePrefs([
  Map<String, Object> initial = const {},
]) async {
  SharedPreferences.setMockInitialValues(initial);
  return AppPreferenceManager(await SharedPreferences.getInstance());
}
