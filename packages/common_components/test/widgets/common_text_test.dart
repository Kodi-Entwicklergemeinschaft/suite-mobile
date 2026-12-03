import 'package:common_components/src/widgets/common_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('CommonText', (tester) async {
    await tester.pumpWidgetApp(const CommonText(titleText: 'hello'));
    expect(find.text('hello'), findsOneWidget);
    await tester.pumpWidgetApp(
      const CommonText(
        titleText: 'x',
        textStyle: TextStyle(fontWeight: FontWeight.bold),
      ),
    );
    expect(find.text('x'), findsOneWidget);
    await tester.pumpWidgetApp(
      const CommonText(titleText: 'y', textAlign: TextAlign.center),
    );
    expect(find.text('y'), findsOneWidget);
  });
}
