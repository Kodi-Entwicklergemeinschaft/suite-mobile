import 'package:template_b/core/constants/common_enums.dart';

/// State representing the "request email change" step (step 1)
class EmailChangeState {
  final StateEnum state;
  final String? message;
  final String? newEmail;

  const EmailChangeState({
    this.state = StateEnum.initial,
    this.message,
    this.newEmail,
  });

  bool get isLoading => state.isLoading;
  bool get isSuccess => state == StateEnum.success;
  bool get hasError =>
      state == StateEnum.error || state == StateEnum.errorSnackBar;

  EmailChangeState copyWith({
    StateEnum? state,
    String? message,
    String? newEmail,
  }) {
    return EmailChangeState(
      state: state ?? this.state,
      message: message,
      newEmail: newEmail ?? this.newEmail,
    );
  }
}
