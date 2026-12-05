import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/auth/data/models/request_model/forgot_password_request_model.dart';
import 'package:template_b/feat/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:template_b/feat/auth/ui/forgot_password_screen.dart';

import '../../../helpers/profile_l10n.dart';

class MockForgotUseCase extends Mock implements ForgotPasswordUseCase {}

class _FakeReq extends Fake implements ForgotPasswordRequestModel {}

void main() {
  late MockForgotUseCase uc;

  setUpAll(() => registerFallbackValue(_FakeReq()));
  setUp(() => uc = MockForgotUseCase());

  Future<void> pump(WidgetTester tester) => tester.pumpAppL10n(
    const ForgotPasswordScreen(),
    overrides: [forgotPasswordUseCaseProvider.overrideWithValue(uc)],
  );

  testWidgets('shows required error and does not submit empty form', (
    tester,
  ) async {
    await pump(tester);
    expect(find.byType(TextFormField), findsOneWidget);

    await tester.tap(find.text('reset_password'));
    await tester.pump();

    expect(find.text('error_field_required'), findsOneWidget);
    verifyNever(() => uc(any()));
  });

  testWidgets('submits trimmed username to the use case', (tester) async {
    when(() => uc(any())).thenAnswer((_) async => Left(Exception('nope')));
    await pump(tester);

    await tester.enterText(find.byType(TextFormField), '  jane_doe  ');
    await tester.tap(find.text('reset_password'));
    await tester.pump();
    await tester.pump();

    final req =
        verify(() => uc(captureAny())).captured.single
            as ForgotPasswordRequestModel;
    expect(req.username, 'jane_doe');
    expect(find.text('error_field_required'), findsNothing);
    // let any snackbar timers finish
    await tester.pump(const Duration(seconds: 10));
  });
}
