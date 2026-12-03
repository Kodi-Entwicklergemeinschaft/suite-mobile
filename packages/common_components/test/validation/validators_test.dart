import 'package:common_components/src/validation/validation_error.dart';
import 'package:common_components/src/validation/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.required', () {
    test('blank is required, anything else passes', () {
      expect(Validators.required(null), ValidationError.required);
      expect(Validators.required('   '), ValidationError.required);
      expect(Validators.required('x'), isNull);
    });
  });

  group('Validators.email', () {
    test('accepts plain addresses', () {
      for (final email in ['anna@example.de', 'anna.mueller@stadt-x.de']) {
        expect(Validators.email(email), isNull, reason: email);
      }
    });

    test('accepts + aliases and %', () {
      for (final email in ['name+tag@gmail.com', 'user%dept@example.com']) {
        expect(Validators.email(email), isNull, reason: email);
      }
    });

    test('ignores surrounding spaces', () {
      expect(Validators.email('  anna@example.de  '), isNull);
    });

    test('rejects malformed addresses', () {
      for (final email in ['abc', 'a@b', '+tag@gmail.com', 'a b@c.de']) {
        expect(
          Validators.email(email),
          ValidationError.invalidEmail,
          reason: email,
        );
      }
    });

    test('blank is required', () {
      expect(Validators.email(''), ValidationError.required);
    });
  });

  group('Validators.password', () {
    test('accepts a strong password', () {
      expect(Validators.password('Abcdef1!'), isNull);
    });

    test('rejects whitespace anywhere, incl. tabs and NBSP', () {
      for (final value in [
        ' Abcdef1!',
        'Abcdef1! ',
        'Abc def1!',
        'Abcdef1!\t',
        'Abc def1!',
      ]) {
        expect(
          Validators.password(value),
          ValidationError.passwordHasSpaces,
          reason: value,
        );
      }
    });

    test('whitespace-only is required', () {
      expect(Validators.password('    '), ValidationError.required);
    });

    test('enforces 8 to 50 characters', () {
      expect(Validators.password('Abc1!'), ValidationError.passwordTooShort);
      expect(Validators.password('Abcdef1!' * 6 + 'Ab'), isNull); // 50
      expect(
        Validators.password('Abcdef1!' * 6 + 'Abc'), // 51
        ValidationError.passwordTooLong,
      );
    });

    test('needs lowercase, uppercase, digit and special', () {
      for (final value in ['abcdef1!', 'ABCDEF1!', 'Abcdefg!', 'Abcdefg1']) {
        expect(
          Validators.password(value),
          ValidationError.passwordTooWeak,
          reason: value,
        );
      }
    });

    test('umlauts count as lower / uppercase letters', () {
      for (final value in ['äBCDEF1!', 'ßBCDEF1!', 'Äbcdef1!', 'Öbcdef1!']) {
        expect(Validators.password(value), isNull, reason: value);
      }
    });

    test('umlauts are not special characters', () {
      expect(Validators.password('äöüäöü1!'), ValidationError.passwordTooWeak);
      expect(Validators.password('Müllerab'), ValidationError.passwordTooWeak);
    });
  });

  group('PasswordStrength', () {
    test('reports each rule', () {
      final s = PasswordStrength.of('abc 1');
      expect(s.hasMinLength, isFalse);
      expect(s.hasLowercase, isTrue);
      expect(s.hasUppercase, isFalse);
      expect(s.hasDigit, isTrue);
      expect(s.hasSpecial, isFalse);
      expect(s.hasNoSpaces, isFalse);
      expect(s.isStrong, isFalse);
      expect(PasswordStrength.of('Abcdef1!').isStrong, isTrue);
    });
  });

  group('Validators.confirmPassword', () {
    test('matches an identical password', () {
      expect(Validators.confirmPassword('Abcdef1!', 'Abcdef1!'), isNull);
    });

    test('compares exactly, spaces included', () {
      expect(
        Validators.confirmPassword('Abcdef1! ', 'Abcdef1!'),
        ValidationError.passwordsDontMatch,
      );
      expect(
        Validators.confirmPassword('Abcdef1!', 'Abcdef2!'),
        ValidationError.passwordsDontMatch,
      );
    });

    test('blank is required', () {
      expect(
        Validators.confirmPassword(' ', 'Abcdef1!'),
        ValidationError.required,
      );
    });
  });

  group('Validators.username', () {
    test('accepts lowercase a-z, ä ö ü ß, digits and _', () {
      for (final name in ['john_123', 'jürgen_92', 'straße_1', 'köln_öl_1']) {
        expect(Validators.username(name), isNull, reason: name);
      }
    });

    test('enforces 6 to 15 characters', () {
      expect(Validators.username('john'), ValidationError.usernameTooShort);
      expect(
        Validators.username('john_doe_the_first'),
        ValidationError.usernameTooLong,
      );
    });

    test('rejects spaces', () {
      expect(
          Validators.username('john doe'), ValidationError.usernameHasSpaces);
    });

    test('rejects uppercase, non-German letters and symbols', () {
      for (final name in [
        'John_123',
        'Jürgen_92',
        'ÄRGER_12',
        'renée_01',
        'søren_12',
        'çelik_123',
        'иван_92',
        'jürgen-92',
      ]) {
        expect(
          Validators.username(name),
          ValidationError.usernameInvalidChars,
          reason: name,
        );
      }
    });
  });

  group('Validators.name', () {
    test('accepts letters from any language', () {
      for (final name in [
        'Anna',
        'Jürgen Müller',
        'Groß',
        'Ørsted',
        'René',
        'René', // decomposed: e + combining acute
        'Şahin',
        'Иван',
        'محمد',
      ]) {
        expect(Validators.name(name), isNull, reason: name);
      }
    });

    test('accepts hyphens, periods and apostrophe variants', () {
      for (final name in [
        "O'Brien",
        'O’Brien',
        'D‘Angelo',
        'OʼNeil',
        'D`Arcy',
        'D´Amato',
        'Hans-Peter',
        'Dr. Meier',
      ]) {
        expect(Validators.name(name), isNull, reason: name);
      }
    });

    test('rejects symbols', () {
      for (final name in [
        'Anna!',
        'a@b',
        'Max_Mustermann',
        '<script>',
        '12345',
        'Anna2',
      ]) {
        expect(
          Validators.name(name),
          ValidationError.invalidName,
          reason: name,
        );
      }
    });

    test('blank is required', () {
      expect(Validators.name('   '), ValidationError.required);
    });
  });

  group('Validators.phone', () {
    test('accepts digits with separators and a leading +', () {
      for (final phone in [
        '+49 931 123-456',
        '(0931) 123456',
        '0931123456',
        '030/1234567',
      ]) {
        expect(Validators.phone(phone), isNull, reason: phone);
      }
    });

    test('rejects dots, letters and inner +', () {
      for (final phone in ['0931.123', '0931abc', '49+931']) {
        expect(
          Validators.phone(phone),
          ValidationError.invalidPhone,
          reason: phone,
        );
      }
    });
  });

  group('Validators.phone length', () {
    test('rejects numbers over the backend limit of 20 characters', () {
      expect(Validators.phone('+49 (0) 151 1234 567'), isNull);
      expect(
        Validators.phone('+49 (0) 151 1234 5678'),
        ValidationError.invalidPhone,
      );
    });
  });

  group('Validators.website', () {
    test('empty is valid (optional field)', () {
      expect(Validators.website(null), isNull);
      expect(Validators.website(' '), isNull);
    });

    test('accepts with or without protocol', () {
      for (final url in [
        'https://example.com',
        'http://www.example.de/path',
        'www.example.com',
        'example.com',
        'www.müller.de',
      ]) {
        expect(Validators.website(url), isNull, reason: url);
      }
    });

    test('accepts the protocol in any case', () {
      for (final url in ['HTTPS://example.de', 'Http://Example.com/Path']) {
        expect(Validators.website(url), isNull, reason: url);
      }
    });

    test('rejects malformed values', () {
      for (final url in ['not a site', 'example', 'ftp://example.com']) {
        expect(
          Validators.website(url),
          ValidationError.invalidWebsite,
          reason: url,
        );
      }
    });
  });

  group('Validators.normalizeWebsite', () {
    test('adds https:// when there is no protocol', () {
      expect(Validators.normalizeWebsite('example.com'), 'https://example.com');
      expect(
        Validators.normalizeWebsite(' www.müller.de '),
        'https://www.müller.de',
      );
    });

    test('keeps a protocol and keeps empty empty', () {
      expect(
        Validators.normalizeWebsite('http://example.com'),
        'http://example.com',
      );
      expect(
        Validators.normalizeWebsite('HTTPS://example.com'),
        'HTTPS://example.com',
      );
      expect(Validators.normalizeWebsite('  '), '');
    });
  });
}
