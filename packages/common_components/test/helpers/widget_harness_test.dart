import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('harness renders key translation', (tester) async {
    await tester.pumpWidgetApp(const Text('x'));
    await tester.pump();
    expect(find.text('x'), findsOneWidget);
  });
}
