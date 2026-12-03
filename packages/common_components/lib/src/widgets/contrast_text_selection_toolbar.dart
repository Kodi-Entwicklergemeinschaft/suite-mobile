import 'package:flutter/material.dart';

/// `contextMenuBuilder` for text fields: the Cut/Copy/Paste/Share bar.
///
/// Flutter's Android selection toolbar takes its background from
/// `colorScheme.surface` and its label color from `colorScheme.onSurface`.
/// Themes that pick `surface` independently of `onSurface` (e.g. a dark
/// surface on the light theme) end up with black labels on a dark bar and
/// vice versa. This picks a label color that contrasts with the bar, so it
/// is readable in both light and dark mode. Themes that already contrast are
/// unaffected.
Widget contrastTextSelectionToolbar(
  BuildContext context,
  EditableTextState editableTextState,
) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final labelColor =
      ThemeData.estimateBrightnessForColor(scheme.surface) == Brightness.dark
          ? Colors.white
          : Colors.black;

  return Theme(
    data: theme.copyWith(
      colorScheme: scheme.copyWith(onSurface: labelColor),
      // The overflow (three dots) button is an IconButton, so it takes its
      // color from the icon button theme (which apps often set to their
      // primary color), not from the icon theme or text color.
      iconTheme: theme.iconTheme.copyWith(color: labelColor),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: labelColor),
      ),
    ),
    child: AdaptiveTextSelectionToolbar.editableText(
      editableTextState: editableTextState,
    ),
  );
}

/// Same as [contrastTextSelectionToolbar], for `SelectionArea` (read-only
/// content such as addresses, phone numbers and emails).
Widget contrastSelectableRegionToolbar(
  BuildContext context,
  SelectableRegionState selectableRegionState,
) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final labelColor =
      ThemeData.estimateBrightnessForColor(scheme.surface) == Brightness.dark
          ? Colors.white
          : Colors.black;

  return Theme(
    data: theme.copyWith(
      colorScheme: scheme.copyWith(onSurface: labelColor),
      // The overflow (three dots) button is an IconButton, so it takes its
      // color from the icon button theme (which apps often set to their
      // primary color), not from the icon theme or text color.
      iconTheme: theme.iconTheme.copyWith(color: labelColor),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: labelColor),
      ),
    ),
    child: AdaptiveTextSelectionToolbar.selectableRegion(
      selectableRegionState: selectableRegionState,
    ),
  );
}

/// Selection highlight and handles that stand out against [background]: the
/// secondary (brighter) color on a dark background, the primary color on a
/// light one. Wrap a text field in a `TextSelectionTheme` with this when its
/// own fill differs from the app theme's (e.g. a dark search bar in light
/// mode), so selected text isn't dark-on-dark.
TextSelectionThemeData contrastSelectionTheme(
  BuildContext context,
  Color background,
) {
  final scheme = Theme.of(context).colorScheme;
  final onDark =
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark;
  final accent = onDark ? scheme.secondary : scheme.primary;
  return TextSelectionThemeData(
    selectionColor: accent.withValues(alpha: onDark ? 0.55 : 0.35),
    selectionHandleColor: accent,
  );
}
