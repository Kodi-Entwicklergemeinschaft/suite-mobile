import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/domain/usecases/delete_account_usecase.dart';
import 'package:template_b/feat/profile/presentation/screens/profile_settings_screen.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';

import '../../../../helpers/profile_mocks.dart';
import '../../../../helpers/profile_ui_fakes.dart';
import '../../../../helpers/profile_ui_harness.dart';
import '../../../../helpers/screen_harness.dart';

void main() {
  setUpAll(() async {
    await initScreenHarness();
    registerFallbackValue(const NoParams());
  });

  Future<(GoRouter, RecordingAnalytics, MockDeleteAccountUseCase)> pump(
    WidgetTester t, {
    bool loggedIn = true,
  }) async {
    final analytics = RecordingAnalytics();
    final uc = MockDeleteAccountUseCase();
    final router = await t.pumpNamedScreen(
      const ProfileSettingsScreen(),
      overrides: [
        ...await profileUiOverrides(loggedIn: loggedIn, analytics: analytics),
        profileControllerProvider.overrideWith(
          () => UiProfileNotifier(ProfileState(data: ProfileModel(id: 'u1'))),
        ),
        deleteAccountUseCaseProvider.overrideWithValue(uc),
      ],
      stubNames: ['edit_profile', 'change_password', 'change_email', 'splash'],
    );
    return (router, analytics, uc);
  }

  testWidgets('edit profile row navigates and tracks', (t) async {
    final (router, analytics, _) = await pump(t);
    await t.tap(find.text('edit_profile'));
    await t.pumpAndSettle();
    expect(router.currentLocation, '/edit_profile');
    expect(analytics.sawAction('edit_profile_open_click'), isTrue);
  });

  testWidgets('change password row navigates', (t) async {
    final (router, analytics, _) = await pump(t);
    await t.tap(find.text('change_password'));
    await t.pumpAndSettle();
    expect(router.currentLocation, '/change_password');
    expect(analytics.sawAction('change_password_open_click'), isTrue);
  });

  testWidgets('change email row navigates for logged in user', (t) async {
    final (router, analytics, _) = await pump(t);
    await t.tap(find.text('change_email'));
    await t.pumpAndSettle();
    expect(router.currentLocation, '/change_email');
    expect(analytics.sawAction('change_email_open_click'), isTrue);
  });

  testWidgets('back button pops to the previous screen', (t) async {
    final router = await t.pumpNamedScreen(
      const ProfileSettingsScreen(),
      overrides: [
        ...await profileUiOverrides(),
        profileControllerProvider.overrideWith(() => UiProfileNotifier()),
      ],
      stubNames: ['edit_profile'],
    );
    await t.tap(find.text('edit_profile'));
    await t.pumpAndSettle();
    router.pop();
    await t.pumpAndSettle();
    expect(router.currentLocation, '/');
  });

  testWidgets('failed delete shows the error and stays on screen', (t) async {
    final (router, _, uc) = await pump(t);
    when(
      () => uc.call(any(), userId: any(named: 'userId')),
    ).thenAnswer((_) async => Left(Exception('nope')));
    await t.tap(find.text('delete_account'));
    await t.pumpAndSettle();
    await t.tap(find.text('ok'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    verify(() => uc.call(any(), userId: 'u1')).called(1);
    expect(find.textContaining('nope'), findsOneWidget);
    expect(router.currentLocation, '/');
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('successful delete goes to splash', (t) async {
    final (router, _, uc) = await pump(t);
    when(
      () => uc.call(any(), userId: any(named: 'userId')),
    ).thenAnswer((_) async => const Right(null));
    await t.tap(find.text('delete_account'));
    await t.pumpAndSettle();
    await t.tap(find.text('ok'));
    await t.pumpAndSettle();
    expect(router.currentLocation, '/splash');
  });
}
