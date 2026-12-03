import 'package:common_components/src/widgets/loading_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('LoadingDialog', (tester) async {
    final dialog = LoadingDialog();
    await tester.pumpWidgetApp(
      Builder(
        builder: (context) {
          return Scaffold(
            body: ElevatedButton(
              onPressed: () {
                dialog.show(context);
                dialog.hide();
              },
              child: const Text('Show'),
            ),
          );
        },
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
  });
}
