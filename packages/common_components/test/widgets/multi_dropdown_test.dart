import 'package:common_components/src/widgets/multi_drop_down/multi_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

const _items = [
  MultiSelectItem(value: 'apple', label: 'Apple'),
  MultiSelectItem(value: 'banana', label: 'Banana'),
  MultiSelectItem(value: 'cherry', label: 'Cherry'),
];

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('shows hint when nothing is selected', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: MultiSelectDropdown<String>(
          items: _items,
          hint: 'Pick fruit',
          searchHint: 'Search fruit',
          noItemsFoundText: 'Nothing found',
          onSelectionChanged: (_) {},
        ),
      ),
    );
    expect(find.text('Pick fruit'), findsOneWidget);
  });

  testWidgets('opens overlay and selects multiple values', (tester) async {
    final changes = <List<String>>[];
    await tester.pumpWidgetApp(
      Scaffold(
        body: MultiSelectDropdown<String>(
          items: _items,
          hint: 'Pick fruit',
          searchHint: 'Search fruit',
          noItemsFoundText: 'Nothing found',
          onSelectionChanged: changes.add,
        ),
      ),
    );
    await tester.tap(find.text('Pick fruit'));
    await tester.pumpAndSettle();
    expect(find.text('Search fruit'), findsOneWidget);

    await tester.tap(find.text('Apple'));
    await tester.pumpAndSettle();
    expect(changes.last, ['apple']);

    await tester.tap(find.text('Banana'));
    await tester.pumpAndSettle();
    expect(changes.last, containsAll(['apple', 'banana']));

    await tester.tapAt(const Offset(320, 760));
    await tester.pumpAndSettle();
    expect(find.text('Search fruit'), findsNothing);
  });

  testWidgets('removing a chip updates selection', (tester) async {
    final changes = <List<String>>[];
    await tester.pumpWidgetApp(
      Scaffold(
        body: MultiSelectDropdown<String>(
          items: _items,
          hint: 'Pick fruit',
          searchHint: 'Search fruit',
          noItemsFoundText: 'Nothing found',
          initialValues: const ['apple', 'banana'],
          onSelectionChanged: changes.add,
        ),
      ),
    );
    expect(find.text('Apple'), findsOneWidget);
    expect(find.text('Banana'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();
    expect(changes.last.length, 1);
  });

  testWidgets('maxSelection prevents selecting beyond the limit', (
    tester,
  ) async {
    final changes = <List<String>>[];
    await tester.pumpWidgetApp(
      Scaffold(
        body: MultiSelectDropdown<String>(
          items: _items,
          hint: 'Pick one',
          searchHint: 'Search fruit',
          noItemsFoundText: 'Nothing found',
          maxSelection: 1,
          onSelectionChanged: changes.add,
        ),
      ),
    );
    await tester.tap(find.text('Pick one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apple'));
    await tester.pumpAndSettle();
    expect(changes.last, ['apple']);
    expect(find.text('Apple'), findsOneWidget);
  });

  testWidgets('search filters items and shows the empty text', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: MultiSelectDropdown<String>(
          items: _items,
          hint: 'Pick fruit',
          searchHint: 'Search fruit',
          noItemsFoundText: 'Nothing found',
          onSelectionChanged: (_) {},
        ),
      ),
    );
    await tester.tap(find.text('Pick fruit'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nothing found'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'ban');
    await tester.pumpAndSettle();
    expect(find.text('Banana'), findsOneWidget);
    expect(find.text('Apple'), findsNothing);

    await tester.tapAt(const Offset(320, 760));
    await tester.pumpAndSettle();
    expect(find.text('Search fruit'), findsNothing);
  });

  testWidgets('more than maxVisibleChips shows a +N more chip', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: MultiSelectDropdown<String>(
          items: _items,
          hint: 'Pick fruit',
          searchHint: 'Search fruit',
          noItemsFoundText: 'Nothing found',
          initialValues: const ['apple', 'banana', 'cherry'],
          maxVisibleChips: 2,
          onSelectionChanged: (_) {},
        ),
      ),
    );
    expect(find.text('+1 more'), findsOneWidget);
  });
}
