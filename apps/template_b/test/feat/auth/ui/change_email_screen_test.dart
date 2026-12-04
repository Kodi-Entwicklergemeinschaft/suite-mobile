import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/auth/data/models/request_model/email_change_request_model.dart';
import 'package:template_b/feat/auth/domain/usecases/email_change_usecase.dart';
import 'package:template_b/feat/auth/ui/change_email_screen.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';

import '../../../helpers/profile_l10n.dart';

class MockRequestUc extends Mock implements RequestEmailChangeUseCase {}

class _FakeReq extends Fake implements EmailChangeRequestModel {}

class _FakeProfile extends ProfileNotifier {
  @override
  ProfileState build() => ProfileState();
}

void main() {
  late MockRequestUc uc;

  setUpAll(() => registerFallbackValue(_FakeReq()));
  setUp(() => uc = MockRequestUc());

  Future<void> pump(WidgetTester tester) => tester.pumpAppL10n(
    const ChangeEmailScreen(),
    overrides: [
      requestEmailChangeUseCaseProvider.overrideWithValue(uc),
      profileControllerProvider.overrideWith(() => _FakeProfile()),
    ],
  );

  testWidgets('empty email shows required error', (tester) async {
    await pump(tester);
    await tester.tap(find.text('send_verification_code'));
    await tester.pump();
    expect(find.text('error_field_required'), findsOneWidget);
    verifyNever(() => uc(any()));
  });

  testWidgets('invalid email shows invalid-email error', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextFormField), 'not-an-email');
    await tester.tap(find.text('send_verification_code'));
    await tester.pump();
    expect(find.text('error_invalid_email'), findsOneWidget);
    verifyNever(() => uc(any()));
  });

  testWidgets('valid email is sent trimmed to the use case', (tester) async {
    when(() => uc(any())).thenAnswer((_) async => Left(Exception('x')));
    await pump(tester);
    await tester.enterText(find.byType(TextFormField), ' new@mail.de ');
    await tester.tap(find.text('send_verification_code'));
    await tester.pump();
    await tester.pump();
    final req =
        verify(() => uc(captureAny())).captured.single
            as EmailChangeRequestModel;
    expect(req.newEmail, 'new@mail.de');
    await tester.pump(const Duration(seconds: 10));
  });
}
