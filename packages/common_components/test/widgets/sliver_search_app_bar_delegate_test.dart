import 'package:common_components/src/widgets/sliver_search_app_bar_delegate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  SliverSearchAppBarDelegate buildDelegate({
    String? backgroundImage,
    VoidCallback? onMenuPressed,
    Widget child = const Text('search-child'),
  }) {
    return SliverSearchAppBarDelegate(
      minHeight: 80,
      maxHeight: 200,
      backgroundImage: backgroundImage,
      onMenuPressed: onMenuPressed,
      child: child,
    );
  }

  test('exposes min and max extents', () {
    final delegate = buildDelegate();
    expect(delegate.minExtent, 80);
    expect(delegate.maxExtent, 200);
  });

  test('maxExtent never drops below minHeight', () {
    final delegate = SliverSearchAppBarDelegate(
      minHeight: 120,
      maxHeight: 60,
      child: const SizedBox(),
    );
    expect(delegate.maxExtent, 120);
  });

  group('shouldRebuild', () {
    test('is false for identical configuration', () {
      const child = Text('x');
      final a = SliverSearchAppBarDelegate(
        minHeight: 10,
        maxHeight: 20,
        child: child,
      );
      final b = SliverSearchAppBarDelegate(
        minHeight: 10,
        maxHeight: 20,
        child: child,
      );
      expect(a.shouldRebuild(b), isFalse);
    });

    test('is true when heights or child differ', () {
      final childA = const Text('x');
      final childB = const Text('y');
      final base = SliverSearchAppBarDelegate(
        minHeight: 10,
        maxHeight: 20,
        child: childA,
      );
      final taller = SliverSearchAppBarDelegate(
        minHeight: 10,
        maxHeight: 30,
        child: childA,
      );
      final otherChild = SliverSearchAppBarDelegate(
        minHeight: 10,
        maxHeight: 20,
        child: childB,
      );
      expect(base.shouldRebuild(taller), isTrue);
      expect(base.shouldRebuild(otherChild), isTrue);
    });
  });

  testWidgets('builds without a background image and shows the search child', (
    tester,
  ) async {
    await tester.pumpWidgetApp(
      CustomScrollView(
        slivers: [
          SliverPersistentHeader(pinned: true, delegate: buildDelegate()),
          const SliverToBoxAdapter(child: SizedBox(height: 600)),
        ],
      ),
    );
    expect(find.text('search-child'), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);
  });

  testWidgets('menu button is visible and fires onMenuPressed', (tester) async {
    var menuTaps = 0;
    await tester.pumpWidgetApp(
      CustomScrollView(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: buildDelegate(onMenuPressed: () => menuTaps++),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 600)),
        ],
      ),
    );
    expect(find.byIcon(Icons.menu), findsOneWidget);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pump();
    expect(menuTaps, 1);
  });
}
