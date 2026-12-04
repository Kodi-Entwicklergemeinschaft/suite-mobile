import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/utils/validation_helper.dart';

void main() {
  group('ValidationHelper.validateName', () {
    test('accepts names with letters from any language', () {
      for (final name in [
        'Anna',
        'Jürgen Müller',
        'Groß',
        'Ørsted',
        'Åsa',
        'René',
        'Çelik',
        'Şahin',
        'Иван',
        'Олександр',
        'محمد',
        'زهرا',
      ]) {
        expect(ValidationHelper.validateName(name), isNull, reason: name);
      }
    });

    test('still accepts hyphens, apostrophes and periods', () {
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
        expect(ValidationHelper.validateName(name), isNull, reason: name);
      }
    });

    test('accepts a decomposed accent (e + combining acute)', () {
      expect(ValidationHelper.validateName('René'), isNull);
    });

    test('still rejects symbols', () {
      for (final name in ['Anna!', 'a@b', 'Max_Mustermann', '<script>']) {
        expect(
          ValidationHelper.validateName(name),
          'error_invalid_name',
          reason: name,
        );
      }
    });

    test('empty or spaces only is required', () {
      expect(ValidationHelper.validateName('   '), 'error_field_required');
    });
  });
}
