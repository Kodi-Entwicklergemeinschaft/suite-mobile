import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/feat/auth/state/change_password_state.dart';
import 'package:template_b/feat/auth/state/email_change_state.dart';
import 'package:template_b/feat/auth/state/forgot_password_state.dart';
import 'package:template_b/feat/auth/state/signin_state.dart';
import 'package:template_b/feat/auth/state/signup_state.dart';
import 'package:template_b/feat/auth/state/verify_email_change_state.dart';

void main() {
  test('SignInState defaults and getters', () {
    const s = SignInState();
    expect(s.state, StateEnum.initial);
    expect(s.message, isNull);
    expect(s.showPassword, isFalse);
    expect(s.isLoading, isFalse);
    expect(s.isSuccess, isFalse);
    expect(s.hasError, isFalse);
    expect(s.copyWith(state: StateEnum.loadingDialog).isLoading, isTrue);
    expect(s.copyWith(state: StateEnum.success).isSuccess, isTrue);
    expect(s.copyWith(state: StateEnum.error).hasError, isTrue);
    expect(s.copyWith(state: StateEnum.errorSnackBar).hasError, isTrue);
  });

  test('copyWith clears message unless provided (by design)', () {
    final s = const SignInState().copyWith(message: 'm', showPassword: true);
    expect(s.message, 'm');
    final next = s.copyWith(state: StateEnum.success);
    expect(next.message, isNull);
    expect(next.showPassword, isTrue);
  });

  test('SignUpState copyWith preserves flags', () {
    const s = SignUpState();
    expect(s.showPassword, isFalse);
    expect(s.showConfirmPassword, isFalse);
    expect(s.isUsernameFocused, isFalse);
    expect(s.isPasswordFocused, isFalse);
    final n = s.copyWith(
      showPassword: true,
      showConfirmPassword: true,
      isUsernameFocused: true,
      isPasswordFocused: true,
      state: StateEnum.loading,
    );
    expect(n.showPassword && n.showConfirmPassword, isTrue);
    expect(n.isUsernameFocused && n.isPasswordFocused, isTrue);
    expect(n.isLoading, isTrue);
    expect(n.copyWith().showPassword, isTrue);
  });

  test('ForgotPasswordState', () {
    const s = ForgotPasswordState();
    expect(s.state, StateEnum.initial);
    expect(s.copyWith(state: StateEnum.success, message: 'x').isSuccess, true);
    expect(s.copyWith(state: StateEnum.error).hasError, isTrue);
    expect(s.copyWith(state: StateEnum.loading).isLoading, isTrue);
  });

  test('ChangePasswordState visibility flags', () {
    const s = ChangePasswordState();
    expect(s.showCurrentPassword, isFalse);
    expect(s.showNewPassword, isFalse);
    expect(s.showConfirmPassword, isFalse);
    final n = s.copyWith(showNewPassword: true);
    expect(n.showNewPassword, isTrue);
    expect(n.showCurrentPassword, isFalse);
    expect(n.copyWith(state: StateEnum.errorSnackBar).hasError, isTrue);
  });

  test('EmailChangeState keeps newEmail across copyWith', () {
    final s = const EmailChangeState().copyWith(newEmail: 'a@b.de');
    expect(s.copyWith(state: StateEnum.success).newEmail, 'a@b.de');
    expect(s.copyWith(state: StateEnum.success).isSuccess, isTrue);
    expect(s.isLoading, isFalse);
  });

  test('VerifyEmailChangeState canResend depends on countdown', () {
    const s = VerifyEmailChangeState();
    expect(s.canResend, isTrue);
    expect(s.copyWith(resendSecondsRemaining: 5).canResend, isFalse);
    expect(s.copyWith(resendSecondsRemaining: 0).canResend, isTrue);
    expect(s.copyWith(state: StateEnum.errorSnackBar).hasError, isTrue);
  });
}
