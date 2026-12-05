import 'package:template_b/core/constants/common_enums.dart';

/// State representing sign up process
class SignUpState {
  final StateEnum state;
  final String? message;
  final bool showPassword;
  final bool showConfirmPassword;
  final bool isUsernameFocused;
  final bool isPasswordFocused;

  const SignUpState({
    this.state = StateEnum.initial,
    this.message,
    this.showPassword = false,
    this.showConfirmPassword = false,
    this.isUsernameFocused = false,
    this.isPasswordFocused = false,
  });

  bool get isLoading => state.isLoading;
  bool get isSuccess => state == StateEnum.success;
  bool get hasError =>
      state == StateEnum.error || state == StateEnum.errorSnackBar;

  SignUpState copyWith({
    StateEnum? state,
    String? message,
    bool? showPassword,
    bool? showConfirmPassword,
    bool? isUsernameFocused,
    bool? isPasswordFocused,
  }) {
    return SignUpState(
      state: state ?? this.state,
      message: message,
      showPassword: showPassword ?? this.showPassword,
      showConfirmPassword: showConfirmPassword ?? this.showConfirmPassword,
      isUsernameFocused: isUsernameFocused ?? this.isUsernameFocused,
      isPasswordFocused: isPasswordFocused ?? this.isPasswordFocused,
    );
  }
}
