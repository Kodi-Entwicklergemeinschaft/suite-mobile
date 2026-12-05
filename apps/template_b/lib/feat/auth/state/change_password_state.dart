import 'package:template_b/core/constants/common_enums.dart';

/// State representing change password process
class ChangePasswordState {
  final StateEnum state;
  final String? message;
  final bool showCurrentPassword;
  final bool showNewPassword;
  final bool showConfirmPassword;

  const ChangePasswordState({
    this.state = StateEnum.initial,
    this.message,
    this.showCurrentPassword = false,
    this.showNewPassword = false,
    this.showConfirmPassword = false,
  });

  bool get isLoading => state.isLoading;
  bool get isSuccess => state == StateEnum.success;
  bool get hasError =>
      state == StateEnum.error || state == StateEnum.errorSnackBar;

  ChangePasswordState copyWith({
    StateEnum? state,
    String? message,
    bool? showCurrentPassword,
    bool? showNewPassword,
    bool? showConfirmPassword,
  }) {
    return ChangePasswordState(
      state: state ?? this.state,
      message: message,
      showCurrentPassword: showCurrentPassword ?? this.showCurrentPassword,
      showNewPassword: showNewPassword ?? this.showNewPassword,
      showConfirmPassword: showConfirmPassword ?? this.showConfirmPassword,
    );
  }
}
