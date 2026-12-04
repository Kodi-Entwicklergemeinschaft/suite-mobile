import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/utils/validation_helper.dart';

void main() {
  const required = 'error_field_required';

  group('validateEmail', () {
    test('rejects null, empty and whitespace', () {
      expect(ValidationHelper.validateEmail(null), required);
      expect(ValidationHelper.validateEmail(''), required);
      expect(ValidationHelper.validateEmail('   '), required);
    });

    test('accepts valid emails, trimming whitespace', () {
      expect(ValidationHelper.validateEmail('a@b.co'), isNull);
      expect(
        ValidationHelper.validateEmail('first.last-1@mail.example.com'),
        isNull,
      );
      expect(ValidationHelper.validateEmail('  a@b.co  '), isNull);
    });

    test('rejects malformed emails', () {
      for (final v in ['abc', 'a@b', 'a@.com', '@b.com', 'a@b.c', '.a@b.com']) {
        expect(
          ValidationHelper.validateEmail(v),
          'error_invalid_email',
          reason: v,
        );
      }
    });
  });

  group('validatePassword', () {
    test('rejects null and blank', () {
      expect(ValidationHelper.validatePassword(null), required);
      expect(ValidationHelper.validatePassword('  '), required);
    });

    test('rejects too short (<8) before checking strength', () {
      expect(
        ValidationHelper.validatePassword('Aa1!aa'),
        'error_password_too_short',
      );
    });

    test('rejects too long (>50)', () {
      expect(
        ValidationHelper.validatePassword('Aa1!${'a' * 47}'),
        'error_password_too_long',
      );
    });

    test('accepts exactly 50 chars when strong', () {
      expect(ValidationHelper.validatePassword('Aa1!${'a' * 46}'), isNull);
    });

    test('requires all four character classes', () {
      expect(
        ValidationHelper.validatePassword('aaaaaaaa'),
        'error_password_too_weak',
      );
      expect(
        ValidationHelper.validatePassword('Aaaaaaa1'),
        'error_password_too_weak',
      );
      expect(
        ValidationHelper.validatePassword('Aaaaaaa!'),
        'error_password_too_weak',
      );
      expect(
        ValidationHelper.validatePassword('aaaaaa1!'),
        'error_password_too_weak',
      );
    });

    test('accepts a strong password', () {
      expect(ValidationHelper.validatePassword('Passw0rd!'), isNull);
    });
  });

  group('validateUsername', () {
    test('rejects blank', () {
      expect(ValidationHelper.validateUsername(null), required);
      expect(ValidationHelper.validateUsername(''), required);
    });

    test('enforces length bounds 6-15', () {
      expect(
        ValidationHelper.validateUsername('abc12'),
        'error_username_too_short',
      );
      expect(
        ValidationHelper.validateUsername('a' * 16),
        'error_username_too_long',
      );
      expect(ValidationHelper.validateUsername('a' * 6), isNull);
      expect(ValidationHelper.validateUsername('a' * 15), isNull);
    });

    test('rejects spaces', () {
      expect(
        ValidationHelper.validateUsername('user name'),
        'error_username_no_spaces',
      );
    });

    test('rejects uppercase and symbols', () {
      expect(
        ValidationHelper.validateUsername('UserName1'),
        'error_username_lowercase_only',
      );
      expect(
        ValidationHelper.validateUsername('user-name'),
        'error_username_lowercase_only',
      );
    });

    test('accepts lowercase, digits and underscore', () {
      expect(ValidationHelper.validateUsername('user_01'), isNull);
    });
  });

  group('validateConfirmPassword', () {
    test('rejects blank', () {
      expect(ValidationHelper.validateConfirmPassword('', 'x'), required);
      expect(ValidationHelper.validateConfirmPassword(null, 'x'), required);
    });

    test('rejects mismatch and accepts match', () {
      expect(
        ValidationHelper.validateConfirmPassword('a', 'b'),
        'error_passwords_dont_match',
      );
      expect(ValidationHelper.validateConfirmPassword('a', 'a'), isNull);
    });
  });

  group('validateField', () {
    test('only checks non-empty (signin password rule)', () {
      expect(ValidationHelper.validateField(null), required);
      expect(ValidationHelper.validateField('   '), required);
      expect(ValidationHelper.validateField('weak'), isNull);
    });
  });

  group('validateName', () {
    test('rejects blank', () {
      expect(ValidationHelper.validateName(' '), required);
    });

    test('accepts letters, digits, spaces, hyphen, apostrophes, period', () {
      for (final v in ["Anne-Marie", "O'Neil", 'O’Neil', 'J. Doe', 'Max 2']) {
        expect(ValidationHelper.validateName(v), isNull, reason: v);
      }
    });

    test('rejects other symbols', () {
      expect(ValidationHelper.validateName('Max@'), 'error_invalid_name');
      expect(ValidationHelper.validateName('a_b'), 'error_invalid_name');
    });
  });

  group('validatePhoneNumber', () {
    test('rejects blank', () {
      expect(ValidationHelper.validatePhoneNumber(''), required);
    });

    test('accepts digits with separators and leading +', () {
      expect(ValidationHelper.validatePhoneNumber('+49 (931) 123-456'), isNull);
      expect(ValidationHelper.validatePhoneNumber('0931123456'), isNull);
      // German form with a slash.
      expect(ValidationHelper.validatePhoneNumber('030/1234567'), isNull);
    });

    test('rejects numbers over the backend limit of 20 characters', () {
      expect(
        ValidationHelper.validatePhoneNumber('+49 (0) 151 1234 567'),
        isNull,
      );
      expect(
        ValidationHelper.validatePhoneNumber('+49 (0) 151 1234 5678'),
        'error_invalid_phone',
      );
    });

    test('rejects letters, dots and misplaced +', () {
      expect(
        ValidationHelper.validatePhoneNumber('12ab34'),
        'error_invalid_phone',
      );
      expect(
        ValidationHelper.validatePhoneNumber('123.456'),
        'error_invalid_phone',
      );
      expect(
        ValidationHelper.validatePhoneNumber('12+34'),
        'error_invalid_phone',
      );
    });
  });

  group('validateWebsite', () {
    test('is optional', () {
      expect(ValidationHelper.validateWebsite(null), isNull);
      expect(ValidationHelper.validateWebsite('  '), isNull);
    });

    test('accepts with or without protocol', () {
      for (final v in [
        'example.com',
        'www.example.com',
        'http://example.com',
        'https://sub.example.co.uk/path?x=1',
        'www.müller.de',
        'HTTPS://example.com',
        'Https://www.Example.de',
      ]) {
        expect(ValidationHelper.validateWebsite(v), isNull, reason: v);
      }
    });

    test('rejects invalid values', () {
      for (final v in ['example', 'ftp://example.com', 'exa mple.com']) {
        expect(
          ValidationHelper.validateWebsite(v),
          'error_invalid_website',
          reason: v,
        );
      }
    });
  });
}
