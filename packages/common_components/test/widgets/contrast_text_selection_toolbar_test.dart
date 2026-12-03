import 'package:common_components/src/widgets/contrast_text_selection_toolbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  group('contrastSelectionTheme', () {
    testWidgets('picks a bright accent on a dark background', (tester) async {
      late TextSelectionThemeData result;
      late ColorScheme scheme;
      await tester.pumpWidgetApp(
        Builder(
          builder: (context) {
            scheme = Theme.of(context).colorScheme;
            result = contrastSelectionTheme(context, Colors.black);
            return const SizedBox();
          },
        ),
      );
      expect(result.selectionHandleColor, scheme.secondary);
      expect(result.selectionColor!.a, closeTo(0.55, 0.001));
    });

    testWidgets('picks the primary accent on a light background', (
      tester,
    ) async {
      late TextSelectionThemeData result;
      late ColorScheme scheme;
      await tester.pumpWidgetApp(
        Builder(
          builder: (context) {
            scheme = Theme.of(context).colorScheme;
            result = contrastSelectionTheme(context, Colors.white);
            return const SizedBox();
          },
        ),
      );
      expect(result.selectionHandleColor, scheme.primary);
      expect(result.selectionColor!.a, closeTo(0.35, 0.001));
    });
  });

  testWidgets('text selection toolbar renders for a text field', (
    tester,
  ) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: TextField(
          controller: TextEditingController(text: 'hello world'),
          contextMenuBuilder: contrastTextSelectionToolbar,
        ),
      ),
    );
    await tester.longPress(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
  });

  testWidgets('selectable region toolbar renders', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: SelectionArea(
          contextMenuBuilder: contrastSelectableRegionToolbar,
          child: const Text('selectable content'),
        ),
      ),
    );
    await tester.longPress(find.text('selectable content'));
    await tester.pumpAndSettle();
    expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
  });
}
