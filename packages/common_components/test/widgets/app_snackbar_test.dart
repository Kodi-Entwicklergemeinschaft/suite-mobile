import 'package:common_components/src/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('AppSnackBar show', (tester) async {
    await tester.pumpWidgetApp(
      Builder(
        builder: (context) {
          return Scaffold(
            body: ElevatedButton(
              onPressed: () {
                AppSnackBar.show(context, 'Hello');
              },
              child: const Text('Show'),
            ),
          );
        },
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Hello'), findsOneWidget);
  });
}
