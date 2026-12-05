import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/utils/validation_helper.dart';

void main() {
  group('ValidationHelper.validateUsername', () {
    test('accepts lowercase a-z, ä ö ü ß, digits and _', () {
      for (final name in ['john_123', 'jürgen_92', 'straße_1', 'köln_öl_1']) {
        expect(ValidationHelper.validateUsername(name), isNull, reason: name);
      }
    });

    test('rejects uppercase, incl. uppercase umlauts', () {
      for (final name in ['John_123', 'Jürgen_92', 'ÄRGER_12']) {
        expect(
          ValidationHelper.validateUsername(name),
          'error_username_lowercase_only',
          reason: name,
        );
      }
    });

    test('rejects non-German letters, like the backend', () {
      for (final name in ['renée_01', 'søren_12', 'çelik_123', 'иван_92']) {
        expect(
          ValidationHelper.validateUsername(name),
          'error_username_lowercase_only',
          reason: name,
        );
      }
    });

    test('rejects other symbols', () {
      expect(
        ValidationHelper.validateUsername('jürgen-92'),
        'error_username_lowercase_only',
      );
    });
  });
}
