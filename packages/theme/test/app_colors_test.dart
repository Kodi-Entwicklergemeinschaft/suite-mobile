import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:theme/theme.dart';

void main() {
  group('AppColors.fromJson background colors', () {
    test('reads the theme API names lightBackgroundColor / darkBackgroundColor',
        () {
      final colors = AppColors.fromJson({
        'lightBackgroundColor': '#F5F0E6',
        'darkBackgroundColor': '#101820',
      });
      expect(colors.lightBackground, const Color(0xFFF5F0E6));
      expect(colors.darkBackground, const Color(0xFF101820));
    });

    test('reads the cached names lightBackground / darkBackground', () {
      final colors = AppColors.fromJson({
        'lightBackground': '#ABCDEF',
        'darkBackground': '#123456',
      });
      expect(colors.lightBackground, const Color(0xFFABCDEF));
      expect(colors.darkBackground, const Color(0xFF123456));
    });

    test('the API name wins over the cached name', () {
      final colors = AppColors.fromJson({
        'lightBackgroundColor': '#111111',
        'lightBackground': '#222222',
      });
      expect(colors.lightBackground, const Color(0xFF111111));
    });

    test('keeps the defaults when the tenant sets no background', () {
      final colors = AppColors.fromJson({'primaryColor': '#FF0000'});
      expect(colors.lightBackground, AppColors.defaultColors.lightBackground);
      expect(colors.darkBackground, AppColors.defaultColors.darkBackground);
    });

    for (final bad in <Object?>['', '   ', '#12345', 'not-a-color', 42]) {
      test(
          'keeps the defaults for an invalid value: ${bad.runtimeType} '
          '"$bad"', () {
        final colors = AppColors.fromJson({
          'lightBackgroundColor': bad,
          'darkBackgroundColor': bad,
        });
        expect(colors.lightBackground, AppColors.defaultColors.lightBackground);
        expect(colors.darkBackground, AppColors.defaultColors.darkBackground);
      });
    }

    test('survives a toJson / fromJson round trip (the cached theme)', () {
      final original = AppColors.fromJson({
        'lightBackgroundColor': '#F5F0E6',
        'darkBackgroundColor': '#101820',
      });
      final restored = AppColors.fromJson(original.toJson());
      expect(restored.lightBackground, original.lightBackground);
      expect(restored.darkBackground, original.darkBackground);
    });
  });
}
