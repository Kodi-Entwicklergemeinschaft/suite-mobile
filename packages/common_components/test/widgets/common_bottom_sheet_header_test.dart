import 'package:common_components/src/widgets/common_bottom_sheet_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('renders title and close button, fires onClose', (tester) async {
    var closes = 0;
    await tester.pumpWidgetApp(
      Scaffold(
        body: Column(
          children: [
            CommonBottomSheetHeader(
              title: 'Sheet title',
              onClose: () => closes++,
            ),
          ],
        ),
      ),
    );
    expect(find.text('Sheet title'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(closes, 1);
  });

  testWidgets('back button shown when requested and fires onBack', (
    tester,
  ) async {
    var backs = 0;
    await tester.pumpWidgetApp(
      Scaffold(
        body: Column(
          children: [
            CommonBottomSheetHeader(
              title: 'Step',
              showBackButton: true,
              onBack: () => backs++,
              onClose: () {},
            ),
          ],
        ),
      ),
    );
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pump();
    expect(backs, 1);
  });

  testWidgets('trailing widget is rendered after the title', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: Column(
          children: [
            CommonBottomSheetHeader(
              title: 'Title',
              trailing: const Icon(Icons.info_outline),
              onClose: () {},
            ),
          ],
        ),
      ),
    );
    expect(find.byIcon(Icons.info_outline), findsOneWidget);
  });
}
