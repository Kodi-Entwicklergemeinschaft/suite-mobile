import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/services/presentation/shimmer/card_layout_shimmer.dart';
import 'package:template_b/feat/services/presentation/shimmer/service_shimmer_screen.dart';

import '../../../../helpers/profile_ui_harness.dart';
import '../../../../helpers/screen_harness.dart';

void main() {
  setUpAll(initScreenHarness);

  testWidgets('screen shimmer shows header placeholders and a card grid', (
    t,
  ) async {
    await t.pumpNamedScreen(const ServiceShimmerScreen());
    expect(find.byType(CardLayoutShimmer), findsOneWidget);
    // 2 header boxes + title box + card placeholders
    expect(find.byType(CommonShimmer), findsAtLeastNWidgets(4));
    expect(find.bySemanticsLabel('loading_label'), findsWidgets);
  });

  testWidgets('card layout shimmer builds a two column grid on phones', (
    t,
  ) async {
    await t.pumpNamedScreen(
      const Scaffold(body: Column(children: [CardLayoutShimmer()])),
    );
    // The grid sizes columns by a max card width so tablets get more
    // columns; on the phone-sized test screen that is two per row.
    final grid = t.widget<GridView>(find.byType(GridView));
    expect(grid.gridDelegate, isA<SliverGridDelegateWithMaxCrossAxisExtent>());
    final cards = find.descendant(
      of: find.byType(GridView),
      matching: find.byType(CommonShimmer),
    );
    final first = t.getTopLeft(cards.at(0));
    expect(t.getTopLeft(cards.at(1)).dy, first.dy);
    expect(t.getTopLeft(cards.at(2)).dy, greaterThan(first.dy));
    expect(find.byType(CommonShimmer), findsWidgets);
    // keep animation running -> advance a little, nothing left pending
    await t.pump(const Duration(milliseconds: 300));
  });

  testWidgets('renders in dark mode', (t) async {
    await t.pumpNamedScreen(
      const ServiceShimmerScreen(),
      brightness: Brightness.dark,
    );
    expect(find.byType(ServiceShimmerScreen), findsOneWidget);
  });
}
