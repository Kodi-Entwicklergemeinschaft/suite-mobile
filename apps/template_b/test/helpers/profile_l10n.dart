import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:locale/localizations.dart';
import 'package:theme/theme.dart' show AppErrorColors;

import 'pump_app.dart';

class _TestL10nDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _TestL10nDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}

/// Wraps [child] so `'key'.tr` works (returns the key when no translation is
/// registered). Use instead of plain `pumpApp` for widgets calling `.tr`.
extension PumpAppL10n on WidgetTester {
  Future<void> pumpAppL10n(
    Widget child, {
    List<Override> overrides = const [],
    ThemeData? theme,
    Size surfaceSize = const Size(375, 812),
  }) {
    return pumpApp(
      Localizations(
        locale: const Locale('en'),
        delegates: const [
          _TestL10nDelegate(),
          DefaultWidgetsLocalizations.delegate,
          DefaultMaterialLocalizations.delegate,
        ],
        child: Builder(
          builder: (context) {
            initAppLocalizations(context);
            return child;
          },
        ),
      ),
      overrides: overrides,
      theme: theme,
      surfaceSize: surfaceSize,
    );
  }
}

/// Theme carrying the ThemeExtensions that shared sheets/dialogs read.
ThemeData profileTestTheme() => ThemeData(
  extensions: const [
    AppErrorColors(
      success: Colors.green,
      warning: Colors.orange,
      error: Colors.red,
    ),
  ],
);
