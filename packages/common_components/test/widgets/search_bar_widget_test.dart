import 'package:common_components/src/widgets/search_bar_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('renders the default hint', (tester) async {
    await tester.pumpWidgetApp(const Scaffold(body: SearchBarWidget()));
    expect(find.byType(SearchBarWidget), findsOneWidget);
    expect(find.text('search'), findsOneWidget);
  });

  testWidgets('custom hint overrides the default', (tester) async {
    await tester.pumpWidgetApp(
      const Scaffold(body: SearchBarWidget(hintText: 'Find a place')),
    );
    expect(find.text('Find a place'), findsOneWidget);
  });

  testWidgets('forwards onChanged while typing', (tester) async {
    String? value;
    await tester.pumpWidgetApp(
      Scaffold(body: SearchBarWidget(onChanged: (v) => value = v)),
    );
    await tester.enterText(find.byType(TextFormField), 'park');
    await tester.pump();
    expect(value, 'park');
  });

  testWidgets('clear button resets the field', (tester) async {
    final controller = TextEditingController(text: 'abc');
    addTearDown(controller.dispose);
    var clears = 0;
    await tester.pumpWidgetApp(
      Scaffold(
        body: SearchBarWidget(controller: controller, onClear: () => clears++),
      ),
    );
    expect(find.byIcon(Icons.clear), findsOneWidget);
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pump();
    expect(controller.text, isEmpty);
  });

  testWidgets('submitting invokes onDone', (tester) async {
    var done = 0;
    await tester.pumpWidgetApp(
      Scaffold(body: SearchBarWidget(onDone: () => done++)),
    );
    await tester.enterText(find.byType(TextFormField), 'x');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(done, 1);
  });

  testWidgets('tapping invokes onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidgetApp(
      Scaffold(body: SearchBarWidget(onTap: () => taps++)),
    );
    await tester.tap(find.byType(TextFormField));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('permanent suffix and prefix icons are rendered', (tester) async {
    await tester.pumpWidgetApp(
      const Scaffold(
        body: SearchBarWidget(
          prefixIcon: Icon(Icons.search),
          permanentSuffixIcon: Icon(Icons.tune),
        ),
      ),
    );
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.byIcon(Icons.tune), findsOneWidget);
  });
}
