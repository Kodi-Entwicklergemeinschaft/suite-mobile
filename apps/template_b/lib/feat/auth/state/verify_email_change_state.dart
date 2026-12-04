import 'package:template_b/core/constants/common_enums.dart';

/// State representing the "verify email change" step (step 2: OTP entry)
class VerifyEmailChangeState {
  final StateEnum state;
  final String? message;
  final int resendSecondsRemaining;

  const VerifyEmailChangeState({
    this.state = StateEnum.initial,
    this.message,
    this.resendSecondsRemaining = 0,
  });

  bool get isLoading => state.isLoading;
  bool get isSuccess => state == StateEnum.success;
  bool get hasError =>
      state == StateEnum.error || state == StateEnum.errorSnackBar;
  bool get canResend => resendSecondsRemaining <= 0;

  VerifyEmailChangeState copyWith({
    StateEnum? state,
    String? message,
    int? resendSecondsRemaining,
  }) {
    return VerifyEmailChangeState(
      state: state ?? this.state,
      message: message,
      resendSecondsRemaining:
          resendSecondsRemaining ?? this.resendSecondsRemaining,
    );
  }
}
