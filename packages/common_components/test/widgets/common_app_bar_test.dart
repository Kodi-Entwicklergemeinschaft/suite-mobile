import 'package:common_components/src/widgets/common_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('renders the title and actions', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        appBar: CommonAppBar(
          title: 'My title',
          actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.add))],
        ),
      ),
    );
    expect(find.text('My title'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });

  testWidgets('titleWidget overrides the title text', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(
        appBar: const CommonAppBar(
          title: 'ignored',
          titleWidget: Text('custom'),
        ),
      ),
    );
    expect(find.text('custom'), findsOneWidget);
    expect(find.text('ignored'), findsNothing);
  });

  testWidgets('explicit back button invokes onBackPressed', (tester) async {
    var backs = 0;
    await tester.pumpWidgetApp(
      Scaffold(
        appBar: CommonAppBar(
          title: 'Back',
          showBackButton: true,
          onBackPressed: () => backs++,
        ),
      ),
    );
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pump();
    expect(backs, 1);
  });

  testWidgets('no back button at a root route', (tester) async {
    await tester.pumpWidgetApp(
      Scaffold(appBar: const CommonAppBar(title: 'Root')),
    );
    expect(find.byIcon(Icons.chevron_left), findsNothing);
  });

  testWidgets('CommonSliverAppBar renders its title inside a scroll view', (
    tester,
  ) async {
    await tester.pumpWidgetApp(
      CustomScrollView(
        slivers: [
          CommonSliverAppBar(title: 'Sliver', onBackPressed: () {}),
          const SliverToBoxAdapter(child: SizedBox(height: 800)),
        ],
      ),
    );
    expect(find.text('Sliver'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
  });

  testWidgets('CommonSliverAppBar back button pops the route', (tester) async {
    final router = await tester.pumpWidgetApp(
      Scaffold(
        body: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () => context.push('/sliver'),
              child: const Text('open'),
            );
          },
        ),
      ),
      extraRoutes: [
        GoRoute(
          path: '/sliver',
          builder: (_, __) =>
              CustomScrollView(slivers: [CommonSliverAppBar(title: 'Pushed')]),
        ),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Pushed'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(router.currentLocation, '/');
  });
}
