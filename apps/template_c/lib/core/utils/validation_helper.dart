import 'package:common_components/common_components.dart';

/// Template C's adapter over the shared [Validators] in common_components.
///
/// The rules live in common_components so every template validates the
/// same way; this class only maps each [ValidationError] to template C's
/// translation keys, which the screens pass through `.tr`.
class ValidationHelper {
  ValidationHelper._();

  static String? validateEmail(String? value) =>
      messageKey(Validators.email(value));

  /// New password (sign-up, change password), checked exactly as typed.
  /// Not for sign-in: use [validateField] there, since existing passwords
  /// may predate these rules.
  static String? validatePassword(String? value) =>
      messageKey(Validators.password(value));

  static String? validateUsername(String? value) =>
      messageKey(Validators.username(value));

  static String? validateConfirmPassword(String? value, String? password) =>
      messageKey(Validators.confirmPassword(value, password));

  /// Generic non-empty check.
  static String? validateField(String? value, {String? fieldName}) =>
      messageKey(Validators.required(value));

  static String? validateName(String? value) =>
      messageKey(Validators.name(value));

  static String? validatePhoneNumber(String? value) =>
      messageKey(Validators.phone(value));

  static String? validateWebsite(String? value) =>
      messageKey(Validators.website(value));

  /// Template C's translation key for [error], or `null` when valid.
  static String? messageKey(ValidationError? error) => switch (error) {
    null => null,
    ValidationError.required => 'error_field_required',
    ValidationError.invalidEmail => 'error_invalid_email',
    ValidationError.passwordHasSpaces => 'error_password_no_spaces',
    ValidationError.passwordTooShort => 'error_password_too_short',
    ValidationError.passwordTooLong => 'error_password_too_long',
    ValidationError.passwordTooWeak => 'error_password_too_weak',
    ValidationError.passwordsDontMatch => 'error_passwords_dont_match',
    ValidationError.usernameTooShort => 'error_username_too_short',
    ValidationError.usernameTooLong => 'error_username_too_long',
    ValidationError.usernameHasSpaces => 'error_username_no_spaces',
    ValidationError.usernameInvalidChars => 'error_username_lowercase_only',
    ValidationError.invalidName => 'error_invalid_name',
    ValidationError.invalidPhone => 'error_invalid_phone',
    ValidationError.invalidWebsite => 'error_invalid_website',
  };
}
