import 'package:common_components/src/widgets/common_refreshable_list_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  Widget host({
    required List<int> items,
    bool hasNextPage = false,
    bool isLoadingMore = false,
    String? error,
    String errorMessage = 'Error',
    String emptyMessage = 'Nothing here',
    EdgeInsetsGeometry? padding,
    Color? loaderColor,
    Future<void> Function()? onRefresh,
  }) {
    return Scaffold(
      body: CommonRefreshableListView<int>(
        items: items,
        hasNextPage: hasNextPage,
        isLoadingMore: isLoadingMore,
        error: error,
        errorMessage: errorMessage,
        emptyMessage: emptyMessage,
        padding: padding,
        loaderColor: loaderColor,
        onRefresh: onRefresh ?? () async {},
        itemBuilder: (context, item, index) => Text('item $item'),
      ),
    );
  }

  testWidgets('renders the empty message', (tester) async {
    await tester.pumpWidgetApp(host(items: const []));
    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('item 1'), findsNothing);
  });

  testWidgets('renders the error state instead of the empty state', (
    tester,
  ) async {
    await tester.pumpWidgetApp(
      host(items: const [], error: 'boom', errorMessage: 'Failed'),
    );
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Nothing here'), findsNothing);
  });

  testWidgets('renders each item', (tester) async {
    await tester.pumpWidgetApp(host(items: const [1, 2, 3]));
    expect(find.text('item 1'), findsOneWidget);
    expect(find.text('item 2'), findsOneWidget);
    expect(find.text('item 3'), findsOneWidget);
  });

  testWidgets('shows a loader when another page is loading', (tester) async {
    await tester.pumpWidgetApp(
      host(items: const [1], hasNextPage: true, isLoadingMore: true),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('hides the loader when not loading more', (tester) async {
    await tester.pumpWidgetApp(
      host(items: const [1], hasNextPage: true, isLoadingMore: false),
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('uses the supplied padding and loader colour', (tester) async {
    await tester.pumpWidgetApp(
      host(
        items: const [1],
        hasNextPage: true,
        isLoadingMore: true,
        padding: EdgeInsets.zero,
        loaderColor: Colors.red,
      ),
    );
    final list = tester.widget<ListView>(find.byType(ListView));
    expect(list.padding, EdgeInsets.zero);
    final loader = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(loader.color, Colors.red);
  });

  testWidgets('pull to refresh calls onRefresh', (tester) async {
    var refreshes = 0;
    await tester.pumpWidgetApp(
      host(
        items: const [1],
        onRefresh: () async {
          refreshes++;
        },
      ),
    );
    final state = tester.state<RefreshIndicatorState>(
      find.byType(RefreshIndicator),
    );
    final future = state.show();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await future;
    expect(refreshes, 1);
  });
}
