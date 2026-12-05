import 'package:common_components/common_components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/domain/usecases/delete_account_usecase.dart';
import 'package:template_b/feat/profile/presentation/screens/profile_settings_screen.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';

import '../../../helpers/profile_l10n.dart';
import '../../../helpers/profile_mocks.dart';
import '../../../helpers/profile_prefs.dart';

class _FakeProfileNotifier extends ProfileNotifier {
  @override
  ProfileState build() => ProfileState(data: ProfileModel(id: 'u42'));
}

void main() {
  late MockDeleteAccountUseCase deleteUc;
  late MockAnalyticsService analytics;

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(
      AnalyticsEvent(category: 'c', action: 'a', name: 'n'),
    );
  });

  setUp(() {
    deleteUc = MockDeleteAccountUseCase();
    analytics = MockAnalyticsService();
    when(() => analytics.logEvent(any())).thenAnswer((_) async {});
    when(() => analytics.logScreenView(any())).thenAnswer((_) async {});
    when(() => analytics.logScreenEnd(any())).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester tester, {required bool loggedIn}) async {
    final prefs = await makeFakePrefs({StorageKeys.authIsLoggedIn: loggedIn});
    await tester.pumpAppL10n(
      const ProfileSettingsScreen(),
      theme: profileTestTheme(),
      overrides: [
        profileControllerProvider.overrideWith(() => _FakeProfileNotifier()),
        deleteAccountUseCaseProvider.overrideWithValue(deleteUc),
        preferenceManagerProvider.overrideWithValue(prefs),
        analyticsServiceProvider.overrideWithValue(analytics),
      ],
    );
    await tester.pump();
  }

  testWidgets('guest does not see change email', (tester) async {
    await pump(tester, loggedIn: false);
    expect(find.text('edit_profile'), findsOneWidget);
    expect(find.text('change_password'), findsOneWidget);
    expect(find.text('delete_account'), findsOneWidget);
    expect(find.text('change_email'), findsNothing);
  });

  testWidgets('logged in sees change email', (tester) async {
    await pump(tester, loggedIn: true);
    expect(find.text('change_email'), findsOneWidget);
  });

  testWidgets('tapping delete opens confirmation without deleting yet', (
    tester,
  ) async {
    await pump(tester, loggedIn: true);
    await tester.tap(find.text('delete_account'));
    await tester.pumpAndSettle();
    expect(find.text('delete_account_confirm'), findsOneWidget);
    expect(find.text('cancel'), findsOneWidget);
    verifyNever(() => deleteUc.call(any(), userId: any(named: 'userId')));
    verify(() => analytics.logEvent(any())).called(greaterThanOrEqualTo(1));
  });
}
