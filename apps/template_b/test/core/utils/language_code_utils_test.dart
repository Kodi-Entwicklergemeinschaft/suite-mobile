import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/utils/language_code_utils.dart';

void main() {
  group('normalizeLanguageCode', () {
    test('maps country codes dk/se to ISO codes da/sv', () {
      expect(normalizeLanguageCode('dk'), 'da');
      expect(normalizeLanguageCode('se'), 'sv');
    });

    test('is case-insensitive', () {
      expect(normalizeLanguageCode('DK'), 'da');
      expect(normalizeLanguageCode('Se'), 'sv');
      expect(normalizeLanguageCode('EN'), 'en');
    });

    test('passes valid codes through lowercased', () {
      expect(normalizeLanguageCode('de'), 'de');
      expect(normalizeLanguageCode('da'), 'da');
    });

    test('empty string stays empty', () {
      expect(normalizeLanguageCode(''), '');
    });
  });

  group('toBackendLanguageCode', () {
    test('maps ISO da/sv to country codes dk/se', () {
      expect(toBackendLanguageCode('da'), 'dk');
      expect(toBackendLanguageCode('sv'), 'se');
    });

    test('is case-insensitive and passes others through', () {
      expect(toBackendLanguageCode('DA'), 'dk');
      expect(toBackendLanguageCode('En'), 'en');
      expect(toBackendLanguageCode('de'), 'de');
    });

    test('round trips with normalizeLanguageCode', () {
      for (final code in ['da', 'sv', 'en', 'de']) {
        expect(normalizeLanguageCode(toBackendLanguageCode(code)), code);
      }
    });
  });
}
