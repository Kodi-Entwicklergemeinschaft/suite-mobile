import 'package:common_components/common_components.dart';

class ValidationHelper {
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'error_field_required';
    }
    // `+` aliases (name+tag@gmail.com) and `%` are valid and accepted by
    // the backend and the CMS.
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9][a-zA-Z0-9._%+-]*@[a-zA-Z0-9][a-zA-Z0-9.-]*\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(value.trim())) {
      return 'error_invalid_email';
    }
    return null;
  }

  // Password validation: no spaces anywhere (start, middle or end), min 8,
  // max 50, strength (all 4 of lowercase/uppercase/digit/special classes)
  static String? validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'error_field_required';
    }
    if (value.contains(RegExp(r'\s'))) {
      return 'error_password_no_spaces';
    }
    if (value.length < 8) {
      return 'error_password_too_short';
    }
    if (value.length > 50) {
      return 'error_password_too_long';
    }
    final matchedClasses = [
      // Any language's lower / uppercase letters count, so umlauts and
      // accents (ä, Ä, ß, é) do too; plain a-z / A-Z rejected e.g. "äBCDEF1!".
      RegExp(r'\p{Ll}', unicode: true).hasMatch(value),
      RegExp(r'\p{Lu}', unicode: true).hasMatch(value),
      RegExp(r'[0-9]').hasMatch(value),
      RegExp(r'''[!@#$%^&*(),.?":{}|<>_\-+=\[\]~`;/\\]''').hasMatch(value),
    ].where((matched) => matched).length;
    if (matchedClasses < 4) {
      return 'error_password_too_weak';
    }
    return null;
  }

  // Username validation (6-15 chars, lowercase + numbers + underscore only, no spaces, no uppercase)
  static String? validateUsername(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'error_field_required';
    }
    if (value.length < 6) {
      return 'error_username_too_short';
    }
    if (value.length > 15) {
      return 'error_username_too_long';
    }
    if (value.contains(' ')) {
      return 'error_username_no_spaces';
    }
    // Lowercase a-z, German umlauts (ä, ö, ü, ß), digits and underscore:
    // the lowercase half of the backend's USERNAME_PATTERN. Uppercase is
    // rejected (the app sends usernames lowercased).
    final usernameRegex = RegExp(r'^[a-z0-9_äöüß]+$');
    if (!usernameRegex.hasMatch(value)) {
      return 'error_username_lowercase_only';
    }
    return null;
  }

  // Confirm password matching
  static String? validateConfirmPassword(String? value, String? password) {
    if (value == null || value.trim().isEmpty) {
      return 'error_field_required';
    }
    if (value != password) {
      return 'error_passwords_dont_match';
    }
    return null;
  }

  // Generic field validation (non-empty)
  static String? validateField(String? value, {String? fieldName}) {
    if (value == null || value.trim().isEmpty) {
      return 'error_field_required';
    }
    return null;
  }

  // Name validation: letters from any language (ä, ö, ü, ß, é, Arabic,
  // Cyrillic, …) plus their accent marks, digits, spaces, hyphens,
  // apostrophes and periods. Plain a-z rejected real names like "Müller".
  // Apostrophe variants (’ ‘ ʼ ` ´) are allowed because iOS Smart
  // Punctuation turns ' into ‘ on the German keyboard (D‘Angelo).
  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'error_field_required';
    }
    final nameRegex = RegExp(r"^[\p{L}\p{M}0-9\s\-\.'’‘ʼ`´]+$", unicode: true);
    if (!nameRegex.hasMatch(value.trim())) {
      return 'error_invalid_name';
    }
    return null;
  }

  // Phone and website rules live in the shared [Validators], so a backend
  // rule change is made once; only the translation keys are mapped here.
  static String? validatePhoneNumber(String? value) =>
      messageKey(Validators.phone(value));

  /// Send the value through [Validators.normalizeWebsite].
  static String? validateWebsite(String? value) =>
      messageKey(Validators.website(value));

  /// Template B's translation key for [error], or `null` when valid.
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
