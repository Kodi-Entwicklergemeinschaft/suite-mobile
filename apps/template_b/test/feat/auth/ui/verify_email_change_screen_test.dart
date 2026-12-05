import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/controller/verify_email_change_controller.dart';
import 'package:template_b/feat/auth/state/verify_email_change_state.dart';
import 'package:template_b/feat/auth/ui/verify_email_change_screen.dart';

import '../../../helpers/profile_ui_harness.dart';
import '../../../helpers/screen_harness.dart';

class _Verify extends VerifyEmailChangeNotifier {
  _Verify(this.initial);
  final VerifyEmailChangeState initial;
  final confirmed = <String>[];
  final resent = <String>[];

  @override
  VerifyEmailChangeState build() => initial;

  @override
  Future<void> confirmEmailChange({required String otp}) async =>
      confirmed.add(otp);

  @override
  Future<void> resend({required String newEmail}) async => resent.add(newEmail);

  void emit(VerifyEmailChangeState s) => state = s;
}

void main() {
  setUpAll(initScreenHarness);

  late _Verify fake;
  late RecordingAnalytics analytics;

  Future<void> pump(
    WidgetTester t, [
    VerifyEmailChangeState state = const VerifyEmailChangeState(),
  ]) async {
    fake = _Verify(state);
    analytics = RecordingAnalytics();
    await t.pumpNamedScreen(
      const VerifyEmailChangeScreen(newEmail: 'new@x.de'),
      overrides: [
        ...await profileUiOverrides(loggedIn: true, analytics: analytics),
        verifyEmailChangeControllerProvider.overrideWith(() => fake),
      ],
      stubNames: ['bottom_navigation'],
    );
  }

  testWidgets('renders hint, field and confirm button', (t) async {
    await pump(t);
    expect(find.text('enter_verification_code_hint'), findsOneWidget);
    expect(find.text('confirm'), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget);
  });

  testWidgets('empty code is rejected', (t) async {
    await pump(t);
    await t.tap(find.text('confirm'));
    await t.pump();
    expect(find.text('error_field_required'), findsOneWidget);
    expect(fake.confirmed, isEmpty);
  });

  testWidgets('non digit code is rejected', (t) async {
    await pump(t);
    await t.enterText(find.byType(TextFormField), '12ab');
    await t.tap(find.text('confirm'));
    await t.pump();
    expect(find.text('error_invalid_otp'), findsOneWidget);
    expect(fake.confirmed, isEmpty);
  });

  testWidgets('valid code is trimmed, tracked and submitted', (t) async {
    await pump(t);
    await t.enterText(find.byType(TextFormField), ' 123456 ');
    await t.tap(find.text('confirm'));
    await t.pump();
    expect(fake.confirmed, ['123456']);
    expect(analytics.sawAction('change_email_confirm_click'), isTrue);
  });

  testWidgets('keyboard submit confirms as well', (t) async {
    await pump(t);
    await t.enterText(find.byType(TextFormField), '9999');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pump();
    expect(fake.confirmed, ['9999']);
  });

  testWidgets('resend is disabled during the cooldown', (t) async {
    await pump(t, const VerifyEmailChangeState(resendSecondsRemaining: 12));
    expect(find.text('resend_code_in'), findsOneWidget);
    final button = t.widget<TextButton>(find.byType(TextButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('resend is available after the cooldown', (t) async {
    await pump(t);
    await t.tap(find.text('resend_code'));
    await t.pump();
    expect(fake.resent, ['new@x.de']);
    expect(analytics.sawAction('change_email_resend_click'), isTrue);
  });

  testWidgets('success shows a message and goes to bottom navigation', (
    t,
  ) async {
    await pump(t);
    fake.emit(const VerifyEmailChangeState(state: StateEnum.success));
    await t.pump();
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('route:/bottom_navigation')),
      findsOneWidget,
    );
  });

  testWidgets('error clears the field and shows the message', (t) async {
    await pump(t);
    await t.enterText(find.byType(TextFormField), '1234');
    fake.emit(
      const VerifyEmailChangeState(
        state: StateEnum.errorSnackBar,
        message: 'bad code',
      ),
    );
    await t.pump();
    await t.pump();
    expect(find.text('bad code'), findsOneWidget);
    expect(
      t.widget<TextFormField>(find.byType(TextFormField)).controller!.text,
      isEmpty,
    );
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('finishing a resend reports success', (t) async {
    await pump(t);
    fake.emit(const VerifyEmailChangeState(state: StateEnum.loadingDialog));
    await t.pump();
    fake.emit(const VerifyEmailChangeState(message: 'sent again'));
    await t.pump();
    await t.pump();
    expect(find.text('sent again'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
  });
}
