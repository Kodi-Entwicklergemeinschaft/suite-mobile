import 'validation_error.dart';

/// Input rules shared by every template.
///
/// Keep this folder free of UI: no widgets, no translations, no theme.
/// Each validator returns `null` when the value is valid, or a
/// [ValidationError] code that the template turns into its own message.
///
/// The rules mirror what the backend and the CMS accept; when the backend
/// changes a rule, change it here and every template follows.
class Validators {
  Validators._();

  static final _email = RegExp(
    r'^[a-zA-Z0-9][a-zA-Z0-9._%+-]*@[a-zA-Z0-9][a-zA-Z0-9.-]*\.[a-zA-Z]{2,}$',
  );
  static final _whitespace = RegExp(r'\s');
  static final _lowercase = RegExp(r'\p{Ll}', unicode: true);
  static final _uppercase = RegExp(r'\p{Lu}', unicode: true);
  static final _digit = RegExp(r'[0-9]');
  static final _special = RegExp(r'''[!@#$%^&*(),.?":{}|<>_\-+=\[\]~`;/\\]''');
  static final _username = RegExp(r'^[a-z0-9_äöüß]+$');
  static final _name = RegExp(r"^[\p{L}\p{M}\s\-\.'’‘ʼ`´]+$", unicode: true);
  static final _phoneSeparators = RegExp(r'[\s\-()/]');
  static final _phone = RegExp(r'^\+?[0-9]+$');
  static final _schemePrefix = RegExp(r'^https?://', caseSensitive: false);
  // The domain may hold any letter (www.müller.de), as on the backend.
  // Case-insensitive, so HTTPS://Example.de passes too.
  static final _website = RegExp(
    r'^https?:\/\/(www\.)?[\p{L}\p{M}0-9-]+(\.[\p{L}\p{M}0-9-]+)*\.\p{L}{2,}(\/\S*)?$',
    unicode: true,
    caseSensitive: false,
  );

  /// The backend rejects longer phone numbers (`/support/contact-us`).
  static const phoneMaxLength = 20;

  static const passwordMinLength = 8;
  static const passwordMaxLength = 50;
  static const usernameMinLength = 6;
  static const usernameMaxLength = 15;

  static bool _isBlank(String? value) => value == null || value.trim().isEmpty;

  /// Non-empty check for fields without a format rule.
  static ValidationError? required(String? value) =>
      _isBlank(value) ? ValidationError.required : null;

  /// Email address. `+` aliases (name+tag@gmail.com) and `%` are valid and
  /// accepted by the backend and the CMS.
  static ValidationError? email(String? value) {
    if (_isBlank(value)) return ValidationError.required;
    if (!_email.hasMatch(value!.trim())) return ValidationError.invalidEmail;
    return null;
  }

  /// New password (sign-up, change password). Checked exactly as typed:
  /// no whitespace anywhere (start, middle or end, incl. tabs and
  /// non-breaking spaces), 8–50 characters, and all four of lowercase,
  /// uppercase, digit and special character.
  ///
  /// Letters from any language count for the case classes, so umlauts do
  /// too (`äBCDEF1!` passes). Callers must submit the value untrimmed.
  ///
  /// Not for sign-in: existing passwords may predate these rules, so use
  /// [required] there.
  static ValidationError? password(String? value) {
    if (_isBlank(value)) return ValidationError.required;
    if (value!.contains(_whitespace)) return ValidationError.passwordHasSpaces;
    if (value.length < passwordMinLength) {
      return ValidationError.passwordTooShort;
    }
    if (value.length > passwordMaxLength) {
      return ValidationError.passwordTooLong;
    }
    if (!PasswordStrength.of(value).isStrong) {
      return ValidationError.passwordTooWeak;
    }
    return null;
  }

  /// Confirmation must equal [password] exactly, spaces included.
  static ValidationError? confirmPassword(String? value, String? password) {
    if (_isBlank(value)) return ValidationError.required;
    if (value != password) return ValidationError.passwordsDontMatch;
    return null;
  }

  /// Username: 6–15 characters of lowercase a-z, German umlauts (ä ö ü ß),
  /// digits and underscore. This is the lowercase half of the backend's
  /// `USERNAME_PATTERN`; uppercase is rejected because the app sends
  /// usernames lowercased. Other accented letters stay rejected, like the
  /// backend.
  static ValidationError? username(String? value) {
    if (_isBlank(value)) return ValidationError.required;
    if (value!.length < usernameMinLength) {
      return ValidationError.usernameTooShort;
    }
    if (value.length > usernameMaxLength) {
      return ValidationError.usernameTooLong;
    }
    if (value.contains(' ')) return ValidationError.usernameHasSpaces;
    if (!_username.hasMatch(value)) return ValidationError.usernameInvalidChars;
    return null;
  }

  /// Person name: letters from any language plus their accent marks,
  /// spaces, hyphens, periods and apostrophes. No digits, matching the
  /// error text in every template. The apostrophe
  /// variants (’ ‘ ʼ ` ´) are allowed because iOS Smart Punctuation turns
  /// ' into ‘ on the German keyboard (D‘Angelo).
  static ValidationError? name(String? value) {
    if (_isBlank(value)) return ValidationError.required;
    if (!_name.hasMatch(value!.trim())) return ValidationError.invalidName;
    return null;
  }

  /// Phone number: digits with an optional leading `+`; spaces, dashes,
  /// slashes (030/1234567) and parentheses are ignored. Dots are not valid
  /// in phone numbers. At most [phoneMaxLength] characters, the backend
  /// limit.
  static ValidationError? phone(String? value) {
    if (_isBlank(value)) return ValidationError.required;
    if (value!.trim().length > phoneMaxLength) {
      return ValidationError.invalidPhone;
    }
    final cleaned = value.replaceAll(_phoneSeparators, '');
    if (!_phone.hasMatch(cleaned)) return ValidationError.invalidPhone;
    return null;
  }

  /// Optional website: empty is valid. Accepts `https://…`, `http://…`,
  /// `www.…` or a plain domain such as `example.com`.
  static ValidationError? website(String? value) {
    if (_isBlank(value)) return null;
    final trimmed = value!.trim();
    final normalized =
        _schemePrefix.hasMatch(trimmed) ? trimmed : 'https://$trimmed';
    if (!_website.hasMatch(normalized)) return ValidationError.invalidWebsite;
    return null;
  }

  /// The website as the backend accepts it. The backend only adds
  /// `https://` to values starting with `www.`, so a plain `example.com`
  /// (which [website] allows) would fail there. Empty stays empty.
  static String normalizeWebsite(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';
    return _schemePrefix.hasMatch(trimmed) ? trimmed : 'https://$trimmed';
  }
}

/// Which password strength rules a value meets, for a template's rule
/// checklist. Holds data only; each template draws its own checklist.
class PasswordStrength {
  const PasswordStrength({
    required this.hasMinLength,
    required this.hasLowercase,
    required this.hasUppercase,
    required this.hasDigit,
    required this.hasSpecial,
    required this.hasNoSpaces,
  });

  factory PasswordStrength.of(String value) => PasswordStrength(
        hasMinLength: value.length >= Validators.passwordMinLength,
        hasLowercase: Validators._lowercase.hasMatch(value),
        hasUppercase: Validators._uppercase.hasMatch(value),
        hasDigit: Validators._digit.hasMatch(value),
        hasSpecial: Validators._special.hasMatch(value),
        hasNoSpaces: !value.contains(Validators._whitespace),
      );

  final bool hasMinLength;
  final bool hasLowercase;
  final bool hasUppercase;
  final bool hasDigit;
  final bool hasSpecial;
  final bool hasNoSpaces;

  /// All four character classes are present.
  bool get isStrong => hasLowercase && hasUppercase && hasDigit && hasSpecial;
}
