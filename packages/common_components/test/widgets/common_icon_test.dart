import 'package:common_components/src/widgets/common_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('CommonIcon', (tester) async {
    await tester.pumpWidgetApp(const CommonIcon(icon: Icons.home));
    expect(find.byType(CommonIcon), findsOneWidget);
    bool tapped = false;
    await tester.pumpWidgetApp(
      Material(
        child: CommonIcon(icon: Icons.add, onPressed: () => tapped = true),
      ),
    );
    await tester.tap(find.byType(CommonIcon));
    await tester.pump();
    expect(tapped, true);
  });
}
