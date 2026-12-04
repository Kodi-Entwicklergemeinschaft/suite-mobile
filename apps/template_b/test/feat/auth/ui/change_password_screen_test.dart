import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/feat/auth/data/models/request_model/change_password_request_model.dart';
import 'package:template_b/feat/auth/domain/usecases/change_password_usecase.dart';
import 'package:template_b/feat/auth/ui/change_password_screen.dart';

import '../../../helpers/core_auth_helpers.dart';
import '../../../helpers/profile_l10n.dart';

class MockChangePasswordUseCase extends Mock implements ChangePasswordUseCase {}

class _FakeReq extends Fake implements ChangePasswordRequestModel {}

void main() {
  late MockChangePasswordUseCase uc;

  setUpAll(() => registerFallbackValue(_FakeReq()));

  setUp(() => uc = MockChangePasswordUseCase());

  Future<void> pump(WidgetTester tester) async {
    final prefs = await makeRealPrefs();
    final secure = MockSecurePreferences();
    await tester.pumpAppL10n(
      const ChangePasswordScreen(),
      overrides: [
        changePasswordUseCaseProvider.overrideWithValue(uc),
        securePreferencesProvider.overrideWithValue(secure),
        preferenceManagerProvider.overrideWithValue(prefs),
      ],
    );
  }

  Finder field(int i) => find.byType(TextFormField).at(i);

  testWidgets('empty submit shows required/strength errors, no request', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('confirm'));
    await tester.pump();
    expect(find.text('error_field_required'), findsWidgets);
    verifyNever(() => uc(any()));
  });

  testWidgets('current password only needs to be non-empty (not strong)', (
    tester,
  ) async {
    await pump(tester);
    await tester.enterText(field(0), 'weak');
    await tester.enterText(field(1), 'Str0ng!Passw0rd');
    await tester.enterText(field(2), 'Str0ng!Passw0rd');
    when(() => uc(any())).thenAnswer((_) async => Left(Exception('x')));
    await tester.tap(find.text('confirm'));
    await tester.pump();
    await tester.pump();
    final req =
        verify(() => uc(captureAny())).captured.single
            as ChangePasswordRequestModel;
    expect(req.currentPassword, 'weak');
    expect(req.newPassword, 'Str0ng!Passw0rd');
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('weak new password is rejected', (tester) async {
    await pump(tester);
    await tester.enterText(field(0), 'old');
    await tester.enterText(field(1), 'abc');
    await tester.enterText(field(2), 'abc');
    await tester.tap(find.text('confirm'));
    await tester.pump();
    expect(find.text('error_password_too_short'), findsOneWidget);
    verifyNever(() => uc(any()));
  });

  testWidgets('new password equal to current is rejected', (tester) async {
    await pump(tester);
    await tester.enterText(field(0), 'Str0ng!Passw0rd');
    await tester.enterText(field(1), 'Str0ng!Passw0rd');
    await tester.enterText(field(2), 'Str0ng!Passw0rd');
    await tester.tap(find.text('confirm'));
    await tester.pump();
    expect(find.text('error_same_password'), findsOneWidget);
    verifyNever(() => uc(any()));
  });

  testWidgets('mismatching confirmation is rejected', (tester) async {
    await pump(tester);
    await tester.enterText(field(0), 'old');
    await tester.enterText(field(1), 'Str0ng!Passw0rd');
    await tester.enterText(field(2), 'Different1!');
    await tester.tap(find.text('confirm'));
    await tester.pump();
    verifyNever(() => uc(any()));
    expect(find.text('error_passwords_dont_match'), findsOneWidget);
  });
}
