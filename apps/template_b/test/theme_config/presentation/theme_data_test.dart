import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/theme_config/presentation/theme_data.dart';
import 'package:theme/theme.dart';

import '../../helpers/screen_harness.dart';

const _font = AppFont(fontFamily: 'Roboto');
const _colors = AppColors.defaultColors;

ThemeData _build(Brightness b, [AppColors colors = _colors]) =>
    buildThemeData(colors, b, _font);

Color? _resolve(WidgetStateProperty<Color?>? p, Set<WidgetState> s) =>
    p?.resolve(s);

void main() {
  setUpAll(initScreenHarness);

  group('light', () {
    testWidgets('core fields follow the palette', (tester) async {
      final t = _build(Brightness.light);
      expect(t.brightness, Brightness.light);
      expect(t.useMaterial3, isTrue);
      expect(t.primaryColor, _colors.primary);
      expect(t.scaffoldBackgroundColor, _colors.lightBackground);
      expect(t.colorScheme.primary, _colors.primary);
      expect(t.colorScheme.secondary, _colors.secondary);
      expect(t.colorScheme.surface, _colors.surfaceLight);
      expect(t.colorScheme.error, _colors.error);
      expect(t.dividerColor, _colors.dividerColor);
      expect(t.dividerTheme.color, _colors.dividerColor);
      expect(t.dividerTheme.thickness, 1);
    });

    testWidgets('theme extensions are registered', (tester) async {
      final t = _build(Brightness.light);
      expect(t.extension<AppTextColors>()!.normal, _colors.fontDark);
      expect(t.extension<AppTextColors>()!.inverse, _colors.fontLight);
      expect(
        t.extension<AppContainerColors>()!.normal,
        _colors.lightBackground,
      );
      expect(
        t.extension<AppContainerColors>()!.inverse,
        _colors.darkBackground,
      );
      final err = t.extension<AppErrorColors>()!;
      expect(err.success, _colors.success);
      expect(err.warning, _colors.warning);
      expect(err.error, _colors.error);
      final feature = t.extension<AppFeatureColors>()!;
      expect(feature.barBackground, _colors.lightBackground);
      expect(feature.activeChipBackground, _colors.primary);
    });

    testWidgets('app bar uses the primary color', (tester) async {
      final t = _build(Brightness.light);
      expect(t.appBarTheme.backgroundColor, _colors.primary);
      expect(t.appBarTheme.foregroundColor, _colors.lightBackground);
      expect(t.appBarTheme.elevation, 0);
      expect(t.appBarTheme.surfaceTintColor!.a, 0);
    });

    testWidgets('elevated button states', (tester) async {
      final t = _build(Brightness.light);
      final s = t.elevatedButtonTheme.style!;
      expect(s.minimumSize!.resolve({}), const Size(0, 48));
      expect(_resolve(s.backgroundColor, {}), _colors.primary);
      expect(
        _resolve(s.backgroundColor, {WidgetState.pressed}),
        _colors.primary.withValues(alpha: 0.8),
      );
      expect(
        _resolve(s.backgroundColor, {WidgetState.disabled}),
        _colors.secondary.withValues(alpha: 0.3),
      );
      expect(_resolve(s.foregroundColor, {}), _colors.lightBackground);
      expect(
        _resolve(s.foregroundColor, {WidgetState.disabled})!.a,
        lessThan(1),
      );
      expect(s.elevation!.resolve({}), 1.0);
      expect(s.elevation!.resolve({WidgetState.pressed}), 2.0);
      expect(s.elevation!.resolve({WidgetState.disabled}), 0.0);
      final shape = s.shape!.resolve({}) as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(40));
    });

    testWidgets('outlined button states', (tester) async {
      final t = _build(Brightness.light);
      final s = t.outlinedButtonTheme.style!;
      expect(s.side!.resolve({})!.color, _colors.primary);
      expect(
        s.side!.resolve({WidgetState.disabled})!.color,
        _colors.secondary.withValues(alpha: 0.5),
      );
      expect(s.foregroundColor!.resolve({}), _colors.primary);
      expect(
        _resolve(s.overlayColor, {WidgetState.pressed}),
        _colors.primary.withValues(alpha: 0.1),
      );
      expect(_resolve(s.overlayColor, {}), isNull);
    });

    testWidgets('icon button states', (tester) async {
      final t = _build(Brightness.light);
      final s = t.iconButtonTheme.style!;
      expect(_resolve(s.foregroundColor, {}), _colors.fontDark);
      expect(
        _resolve(s.foregroundColor, {WidgetState.disabled})!.a,
        lessThan(1),
      );
      expect(
        _resolve(s.overlayColor, {WidgetState.pressed}),
        _colors.primary.withValues(alpha: 0.1),
      );
      expect(_resolve(s.overlayColor, {}), isNull);
    });

    testWidgets('switch and radio follow primary when selected', (
      tester,
    ) async {
      final t = _build(Brightness.light);
      expect(
        _resolve(t.switchTheme.trackColor, {WidgetState.selected}),
        _colors.primary,
      );
      expect(_resolve(t.switchTheme.trackColor, {}), _colors.secondary);
      expect(
        _resolve(t.switchTheme.thumbColor, {WidgetState.selected}),
        _colors.lightBackground,
      );
      expect(
        _resolve(t.switchTheme.thumbColor, {}),
        _colors.secondary.withValues(alpha: 0.6),
      );
      expect(
        _resolve(t.radioTheme.fillColor, {WidgetState.selected}),
        _colors.primary,
      );
      expect(_resolve(t.radioTheme.fillColor, {}), isNull);
    });

    testWidgets('chip, dialog, sheet and tab themes', (tester) async {
      final t = _build(Brightness.light);
      expect(t.chipTheme.selectedColor, _colors.primary);
      expect(t.chipTheme.side!.color, _colors.secondary);
      expect(t.dialogTheme.backgroundColor, _colors.surfaceLight);
      expect(t.bottomSheetTheme.backgroundColor, _colors.surfaceLight);
      final sheetShape = t.bottomSheetTheme.shape as RoundedRectangleBorder;
      expect(
        sheetShape.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(16)),
      );
      expect(t.tabBarTheme.indicatorColor, _colors.primary);
      expect(t.tabBarTheme.labelColor, _colors.primary);
    });

    testWidgets('text theme takes the palette text color', (tester) async {
      final t = _build(Brightness.light);
      expect(t.textTheme.bodyMedium!.color, _colors.fontDark);
      expect(t.textTheme.titleLarge!.color, _colors.fontDark);
    });
  });

  group('dark', () {
    testWidgets('core fields follow the dark palette', (tester) async {
      final t = _build(Brightness.dark);
      expect(t.brightness, Brightness.dark);
      expect(t.scaffoldBackgroundColor, _colors.darkBackground);
      expect(t.colorScheme.surface, _colors.surfaceDark);
      expect(t.colorScheme.brightness, Brightness.dark);
      expect(t.extension<AppTextColors>()!.normal, _colors.fontLight);
      expect(t.extension<AppTextColors>()!.inverse, _colors.fontDark);
      expect(
        t.extension<AppContainerColors>()!.inverse,
        _colors.lightBackground,
      );
      expect(
        t.extension<AppFeatureColors>()!.barBackground,
        _colors.darkBackground,
      );
    });

    testWidgets('divider is blended into the dark background', (tester) async {
      final t = _build(Brightness.dark);
      final expected = Color.alphaBlend(
        _colors.dividerColor.withValues(alpha: 0.14),
        _colors.darkBackground,
      );
      expect(t.dividerColor, expected);
      expect(t.dividerTheme.color, expected);
      expect(t.dividerColor, isNot(_colors.dividerColor));
    });

    testWidgets('button foreground uses dark background', (tester) async {
      final t = _build(Brightness.dark);
      final s = t.elevatedButtonTheme.style!;
      expect(_resolve(s.foregroundColor, {}), _colors.darkBackground);
      expect(
        _resolve(t.iconButtonTheme.style!.foregroundColor, {}),
        _colors.fontLight,
      );
    });
  });

  group('active chip foreground', () {
    AppColors withPrimary(Color c) => AppColors(
      primary: c,
      secondary: _colors.secondary,
      accent: _colors.accent,
      error: _colors.error,
      success: _colors.success,
      warning: _colors.warning,
      lightBackground: _colors.lightBackground,
      darkBackground: _colors.darkBackground,
      surfaceLight: _colors.surfaceLight,
      surfaceDark: _colors.surfaceDark,
      fontLight: _colors.fontLight,
      fontDark: _colors.fontDark,
      dividerColor: _colors.dividerColor,
    );

    testWidgets('pale primary gets dark text even in dark mode', (
      tester,
    ) async {
      final c = withPrimary(const Color(0xFFFFF3B0));
      for (final b in Brightness.values) {
        expect(
          _build(b, c).extension<AppFeatureColors>()!.activeChipForeground,
          c.fontDark,
        );
      }
    });

    testWidgets('dark primary gets light text', (tester) async {
      final c = withPrimary(const Color(0xFF101040));
      expect(
        _build(
          Brightness.light,
          c,
        ).extension<AppFeatureColors>()!.activeChipForeground,
        c.fontLight,
      );
    });
  });

  testWidgets('theme can be applied to a MaterialApp', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: _build(Brightness.light),
        home: Builder(
          builder: (context) =>
              Text(Theme.of(context).primaryColor.toARGB32().toString()),
        ),
      ),
    );
    expect(find.text(_colors.primary.toARGB32().toString()), findsOneWidget);
  });
}
