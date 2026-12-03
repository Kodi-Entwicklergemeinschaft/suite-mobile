import 'package:common_components/src/widgets/dropdown_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('renders the hint when no value is selected', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: DropdownWidget<String>(
          hint: 'Choose a city',
          value: null,
          items: const ['Musterstadt', 'Musterdorf'],
          itemLabel: (v) => v,
          onChanged: (_) {},
        ),
      ),
    );
    expect(find.text('Choose a city'), findsOneWidget);
  });

  testWidgets('shows the current value label', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: DropdownWidget<String>(
          value: 'Musterstadt',
          items: const ['Musterstadt', 'Musterdorf'],
          itemLabel: (v) => v,
          onChanged: (_) {},
        ),
      ),
    );
    expect(find.text('Musterstadt'), findsOneWidget);
  });

  testWidgets('selecting an item reports it through onChanged', (tester) async {
    String? selected;
    await tester.pumpWidgetApp(
      Scaffold(
        body: DropdownWidget<String>(
          value: null,
          items: const ['Musterstadt', 'Musterdorf'],
          itemLabel: (v) => v,
          onChanged: (v) => selected = v,
        ),
      ),
    );
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Musterdorf').last);
    await tester.pumpAndSettle();
    expect(selected, 'Musterdorf');
  });

  testWidgets('custom suffix icon is used', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: DropdownWidget<String>(
          value: null,
          items: const ['Musterstadt'],
          itemLabel: (v) => v,
          onChanged: (_) {},
          suffixIcon: const Icon(Icons.expand_more),
        ),
      ),
    );
    expect(find.byIcon(Icons.expand_more), findsOneWidget);
  });
}
