import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/utils/validation_helper.dart';

void main() {
  group('ValidationHelper.validatePassword', () {
    test('accepts a strong password', () {
      expect(ValidationHelper.validatePassword('Abcdef1!'), isNull);
    });

    test('rejects a space at the start', () {
      expect(
        ValidationHelper.validatePassword(' Abcdef1!'),
        'error_password_no_spaces',
      );
    });

    test('rejects a space at the end', () {
      expect(
        ValidationHelper.validatePassword('Abcdef1! '),
        'error_password_no_spaces',
      );
    });

    test('rejects spaces inside the password', () {
      expect(
        ValidationHelper.validatePassword('Abc def1!'),
        'error_password_no_spaces',
      );
    });

    test('rejects tabs and non-breaking spaces', () {
      expect(
        ValidationHelper.validatePassword('Abcdef1!\t'),
        'error_password_no_spaces',
      );
      expect(
        ValidationHelper.validatePassword('Abc\u00A0def1!'),
        'error_password_no_spaces',
      );
    });

    test('rejects whitespace-only input as empty', () {
      expect(ValidationHelper.validatePassword('    '), 'error_field_required');
    });
  });

  group('ValidationHelper.validatePassword with umlauts', () {
    test('umlaut counts as the lowercase letter', () {
      expect(ValidationHelper.validatePassword('äBCDEF1!'), isNull);
      expect(ValidationHelper.validatePassword('ßBCDEF1!'), isNull);
    });

    test('umlaut counts as the uppercase letter', () {
      expect(ValidationHelper.validatePassword('Äbcdef1!'), isNull);
      expect(ValidationHelper.validatePassword('Öbcdef1!'), isNull);
    });

    test('still needs both cases, a digit and a special character', () {
      expect(
        ValidationHelper.validatePassword('äöüäöü1!'),
        'error_password_too_weak',
      );
      expect(
        ValidationHelper.validatePassword('Müllerab'),
        'error_password_too_weak',
      );
    });
  });

  group('ValidationHelper.validateConfirmPassword', () {
    test('matches an identical password', () {
      expect(
        ValidationHelper.validateConfirmPassword('Abcdef1!', 'Abcdef1!'),
        isNull,
      );
    });

    test('a trailing space is a mismatch', () {
      expect(
        ValidationHelper.validateConfirmPassword('Abcdef1! ', 'Abcdef1!'),
        'error_passwords_dont_match',
      );
    });

    test('fails on a real mismatch', () {
      expect(
        ValidationHelper.validateConfirmPassword('Abcdef1!', 'Abcdef2!'),
        'error_passwords_dont_match',
      );
    });
  });
}
