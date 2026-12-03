import 'package:common_components/src/widgets/common_floating_label_drop_down.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('renders label and hint', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: CommonFloatingLabelDropDown<String>(
          label: 'Country',
          hintText: 'Select',
          items: const [
            DropdownMenuItem(value: 'de', child: Text('Germany')),
            DropdownMenuItem(value: 'fr', child: Text('France')),
          ],
          onChanged: (_) {},
        ),
      ),
    );
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('Select'), findsOneWidget);
  });

  testWidgets('reports selection', (tester) async {
    String? selected;
    await tester.pumpWidgetApp(
      Scaffold(
        body: CommonFloatingLabelDropDown<String>(
          label: 'Country',
          items: const [
            DropdownMenuItem(value: 'de', child: Text('Germany')),
            DropdownMenuItem(value: 'fr', child: Text('France')),
          ],
          onChanged: (v) => selected = v,
        ),
      ),
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('France').last);
    await tester.pumpAndSettle();
    expect(selected, 'fr');
  });

  testWidgets('disabled dropdown does not open', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: CommonFloatingLabelDropDown<String>(
          label: 'Country',
          isEnabled: false,
          items: const [DropdownMenuItem(value: 'de', child: Text('Germany'))],
          onChanged: (_) {},
        ),
      ),
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Germany'), findsNothing);
  });

  testWidgets('custom icon is rendered', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: CommonFloatingLabelDropDown<String>(
          label: 'Country',
          icon: const Icon(Icons.flag),
          items: const [DropdownMenuItem(value: 'de', child: Text('Germany'))],
          onChanged: (_) {},
        ),
      ),
    );
    expect(find.byIcon(Icons.flag), findsOneWidget);
  });
}
