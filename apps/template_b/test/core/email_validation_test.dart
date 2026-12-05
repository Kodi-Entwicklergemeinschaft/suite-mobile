import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/utils/validation_helper.dart';

void main() {
  group('ValidationHelper.validateEmail', () {
    test('accepts plain addresses', () {
      for (final email in ['anna@example.de', 'anna.mueller@stadt-x.de']) {
        expect(ValidationHelper.validateEmail(email), isNull, reason: email);
      }
    });

    test('accepts + aliases and %', () {
      for (final email in ['name+tag@gmail.com', 'user%dept@example.com']) {
        expect(ValidationHelper.validateEmail(email), isNull, reason: email);
      }
    });

    test('still rejects malformed addresses', () {
      for (final email in ['abc', 'a@b', '+tag@gmail.com', 'a b@c.de']) {
        expect(
          ValidationHelper.validateEmail(email),
          'error_invalid_email',
          reason: email,
        );
      }
    });
  });
}
