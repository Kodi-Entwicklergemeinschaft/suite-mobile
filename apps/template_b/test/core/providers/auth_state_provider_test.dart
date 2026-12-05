import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';

import '../../helpers/core_auth_helpers.dart';
import '../../helpers/provider_container.dart';

void main() {
  late MockAppPreferenceManager prefs;

  setUp(() {
    prefs = MockAppPreferenceManager();
  });

  ProviderContainer build() => makeContainer(
    overrides: [preferenceManagerProvider.overrideWithValue(prefs)],
  );

  test('initial state reflects stored logged-in flag (true)', () {
    when(() => prefs.getBool(StorageKeys.authIsLoggedIn)).thenReturn(true);
    expect(build().read(authStateProvider), isTrue);
  });

  test('initial state reflects stored logged-in flag (false)', () {
    when(() => prefs.getBool(StorageKeys.authIsLoggedIn)).thenReturn(false);
    expect(build().read(authStateProvider), isFalse);
  });

  test('setLoggedIn / setLoggedOut flip the state and notify', () {
    when(() => prefs.getBool(StorageKeys.authIsLoggedIn)).thenReturn(false);
    final container = build();
    final values = <bool>[];
    container.listen(authStateProvider, (_, next) => values.add(next));

    container.read(authStateProvider.notifier).setLoggedIn();
    expect(container.read(authStateProvider), isTrue);
    container.read(authStateProvider.notifier).setLoggedOut();
    expect(container.read(authStateProvider), isFalse);
    expect(values, [true, false]);
  });
}
