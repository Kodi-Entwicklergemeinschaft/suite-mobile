import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/auth/controller/change_password_controller.dart';
import 'package:template_b/feat/auth/data/models/request_model/change_password_request_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/change_password_response_model.dart';
import 'package:template_b/feat/auth/domain/usecases/change_password_usecase.dart';

import '../../../helpers/core_auth_helpers.dart';
import '../../../helpers/provider_container.dart';

class MockChangePasswordUseCase extends Mock implements ChangePasswordUseCase {}

class _FakeReq extends Fake implements ChangePasswordRequestModel {}

void main() {
  late MockChangePasswordUseCase useCase;
  late MockSecurePreferences secure;
  late AppPreferenceManager prefs;

  setUpAll(() => registerFallbackValue(_FakeReq()));

  setUp(() async {
    useCase = MockChangePasswordUseCase();
    secure = MockSecurePreferences();
    when(() => secure.remove(any())).thenAnswer((_) async {});
    prefs = await makeRealPrefs({
      StorageKeys.authIsLoggedIn: true,
      StorageKeys.authRole: 'citizen',
    });
  });

  ProviderContainer build() => makeContainer(
    overrides: [
      changePasswordUseCaseProvider.overrideWithValue(useCase),
      securePreferencesProvider.overrideWithValue(secure),
      preferenceManagerProvider.overrideWithValue(prefs),
    ],
  );

  test('success: logs the user out, sets success, calls onSuccess', () async {
    when(() => useCase(any())).thenAnswer(
      (_) async => Right(ChangePasswordResponseModel(message: 'changed')),
    );
    final c = build();
    // autoDispose provider: keep it alive like a watching screen would.
    c.listen(changePasswordControllerProvider, (_, _) {});
    expect(c.read(authStateProvider), isTrue);
    var called = false;

    await c
        .read(changePasswordControllerProvider.notifier)
        .submitPasswordChange(
          currentPassword: 'old',
          newPassword: 'new',
          onSuccess: () => called = true,
        );
    // The success callback is async and not awaited by the notifier.
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(called, isTrue);
    final s = c.read(changePasswordControllerProvider);
    expect(s.state, StateEnum.success);
    expect(s.message, 'changed');
    expect(c.read(authStateProvider), isFalse);
    verify(() => secure.remove(StorageKeys.authAccessToken)).called(1);
    verify(() => secure.remove(StorageKeys.authRefreshToken)).called(1);
    expect(prefs.getBool(StorageKeys.authIsLoggedIn), isFalse);
    expect(prefs.getStringOrNull(StorageKeys.authRole), isNull);

    final req =
        verify(() => useCase(captureAny())).captured.single
            as ChangePasswordRequestModel;
    expect(req.currentPassword, 'old');
    expect(req.newPassword, 'new');
  });

  test(
    'failure: errorSnackBar, stays logged in, onSuccess not called',
    () async {
      when(
        () => useCase(any()),
      ).thenAnswer((_) async => Left(Exception('wrong')));
      final c = build();
      var called = false;
      await c
          .read(changePasswordControllerProvider.notifier)
          .submitPasswordChange(
            currentPassword: 'old',
            newPassword: 'new',
            onSuccess: () => called = true,
          );
      final s = c.read(changePasswordControllerProvider);
      expect(s.state, StateEnum.errorSnackBar);
      expect(s.message, contains('wrong'));
      expect(called, isFalse);
      expect(c.read(authStateProvider), isTrue);
      verifyNever(() => secure.remove(any()));
    },
  );

  test('use case throwing is caught', () async {
    when(() => useCase(any())).thenThrow(StateError('boom'));
    final c = build();
    await c
        .read(changePasswordControllerProvider.notifier)
        .submitPasswordChange(
          currentPassword: 'a',
          newPassword: 'b',
          onSuccess: () {},
        );
    expect(
      c.read(changePasswordControllerProvider).state,
      StateEnum.errorSnackBar,
    );
  });

  test('visibility toggles and reset', () {
    final c = build();
    final n = c.read(changePasswordControllerProvider.notifier);
    n.toggleCurrentPasswordVisibility();
    n.toggleNewPasswordVisibility();
    n.toggleConfirmPasswordVisibility();
    var s = c.read(changePasswordControllerProvider);
    expect(
      s.showCurrentPassword && s.showNewPassword && s.showConfirmPassword,
      isTrue,
    );
    n.toggleNewPasswordVisibility();
    expect(c.read(changePasswordControllerProvider).showNewPassword, isFalse);
    n.reset();
    s = c.read(changePasswordControllerProvider);
    expect(s.showCurrentPassword, isFalse);
    expect(s.state, StateEnum.initial);
  });
}
