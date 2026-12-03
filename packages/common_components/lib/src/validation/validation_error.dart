/// Why a value failed one of the [Validators] checks.
///
/// Validators return a code, never display text: each template maps these
/// codes to its own translated messages, so the rules are shared while the
/// wording and the UI stay per template.
enum ValidationError {
  required,
  invalidEmail,
  passwordHasSpaces,
  passwordTooShort,
  passwordTooLong,
  passwordTooWeak,
  passwordsDontMatch,
  usernameTooShort,
  usernameTooLong,
  usernameHasSpaces,
  usernameInvalidChars,
  invalidName,
  invalidPhone,
  invalidWebsite,
}
