import 'package:common_components/src/widgets/common_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('renders title, content and buttons', (tester) async {
    await tester.pumpWidgetApp(
      const Scaffold(
        body: CommonSheet(
          title: 'Delete?',
          content: 'This cannot be undone',
          confirmButtonText: 'Yes',
          cancelButtonText: 'No',
        ),
      ),
    );
    expect(find.text('Delete?'), findsOneWidget);
    expect(find.text('This cannot be undone'), findsOneWidget);
    expect(find.text('Yes'), findsOneWidget);
    expect(find.text('No'), findsOneWidget);
  });

  testWidgets('warning type shows the icon', (tester) async {
    await tester.pumpWidgetApp(
      const Scaffold(
        body: CommonSheet(
          title: 'Warning',
          content: 'Careful',
          type: SheetType.warning,
          showIcon: true,
        ),
      ),
    );
    expect(find.byIcon(Icons.warning_rounded), findsOneWidget);
  });

  testWidgets('custom child is rendered and buttons can be hidden', (
    tester,
  ) async {
    await tester.pumpWidgetApp(
      const Scaffold(
        body: CommonSheet(
          title: 'Custom',
          showButtons: false,
          child: Text('child-content'),
        ),
      ),
    );
    expect(find.text('child-content'), findsOneWidget);
    expect(find.text('ok'), findsNothing);
  });

  testWidgets('confirm pops and invokes onConfirm', (tester) async {
    var confirmed = 0;
    final router = await tester.pumpWidgetApp(
      Scaffold(
        body: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => context.push('/sheet'),
              child: const Text('open'),
            );
          },
        ),
      ),
      extraRoutes: [
        GoRoute(
          path: '/sheet',
          builder: (_, __) => Scaffold(
            body: CommonSheet(
              title: 'Confirm',
              content: 'Go?',
              confirmButtonText: 'OK',
              onConfirm: () => confirmed++,
            ),
          ),
        ),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(confirmed, 1);
    expect(router.currentLocation, '/');
  });

  testWidgets('cancel pops and invokes onCancel', (tester) async {
    var cancelled = 0;
    final router = await tester.pumpWidgetApp(
      Scaffold(
        body: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => context.push('/sheet'),
              child: const Text('open'),
            );
          },
        ),
      ),
      extraRoutes: [
        GoRoute(
          path: '/sheet',
          builder: (_, __) => Scaffold(
            body: CommonSheet(
              title: 'Confirm',
              content: 'Go?',
              cancelButtonText: 'Cancel',
              onCancel: () => cancelled++,
            ),
          ),
        ),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(cancelled, 1);
    expect(router.currentLocation, '/');
  });

  testWidgets('show displays a sheet with the given content', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => CommonSheet.show(
                context,
                title: 'Shown',
                content: 'From static helper',
              ),
              child: const Text('open'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Shown'), findsOneWidget);
    expect(find.text('From static helper'), findsOneWidget);
  });

  testWidgets('showWithChild and showConfirmation render', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: Builder(
          builder: (context) {
            return Column(
              children: [
                TextButton(
                  onPressed: () => CommonSheet.showWithChild(
                    context,
                    title: 'With child',
                    child: const Text('inner'),
                  ),
                  child: const Text('open-child'),
                ),
                TextButton(
                  onPressed: () => CommonSheet.showConfirmation(
                    context,
                    title: 'Sure?',
                    content: 'confirm me',
                  ),
                  child: const Text('open-confirm'),
                ),
              ],
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('open-child'));
    await tester.pumpAndSettle();
    expect(find.text('inner'), findsOneWidget);
    expect(find.text('With child'), findsOneWidget);
  });
}
