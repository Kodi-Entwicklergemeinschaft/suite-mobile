import 'package:common_components/src/widgets/app_button.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('AppButton', (tester) async {
    bool tapped = false;
    await tester.pumpWidgetApp(
      AppButton('Click', onPressed: () => tapped = true),
    );
    expect(find.text('Click'), findsOneWidget);
    await tester.tap(find.text('Click'));
    await tester.pump();
    expect(tapped, true);
  });
}
