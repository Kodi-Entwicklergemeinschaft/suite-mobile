import 'package:common_components/src/widgets/image_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('single image has no counter or indicators', (tester) async {
    await tester.pumpWidgetApp(const ImageViewer(images: ['']));
    expect(find.byType(PageView), findsOneWidget);
    expect(find.text('1/1'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
  });

  testWidgets('multiple images show the counter and page between them', (
    tester,
  ) async {
    await tester.pumpWidgetApp(const ImageViewer(images: ['', '']));
    expect(find.text('1/2'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('2/2'), findsOneWidget);
  });

  testWidgets('honours the initial index', (tester) async {
    await tester.pumpWidgetApp(
      const ImageViewer(images: ['', ''], initialIndex: 1),
    );
    expect(find.text('2/2'), findsOneWidget);
  });

  testWidgets('show opens a dismissible dialog and the close button pops it', (
    tester,
  ) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => ImageViewer.show(context, images: const ['']),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(ImageViewer), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.byType(ImageViewer), findsNothing);
  });
}
