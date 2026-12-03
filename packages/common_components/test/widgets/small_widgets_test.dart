import 'package:common_components/src/widgets/common_arrow_back_title_widget.dart';
import 'package:common_components/src/widgets/common_checklist_tile.dart';
import 'package:common_components/src/widgets/common_menu_row.dart';
import 'package:common_components/src/widgets/common_shimmer.dart';
import 'package:common_components/src/widgets/custom_bottom_navigation_bar.dart';
import 'package:common_components/src/widgets/custom_underlined_dropdown.dart';
import 'package:common_components/src/widgets/expandable_text.dart';
import 'package:common_components/src/widgets/filter_chip_widget.dart';
import 'package:common_components/src/widgets/info_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  group('CommonShimmer', () {
    testWidgets('renders child through a shader mask', (tester) async {
      await tester.pumpWidgetApp(
        const CommonShimmer(child: Text('shimmer-child')),
      );
      expect(find.text('shimmer-child'), findsOneWidget);
      expect(find.byType(ShaderMask), findsOneWidget);
    });

    testWidgets('disabled renders child untouched', (tester) async {
      await tester.pumpWidgetApp(
        const CommonShimmer(enabled: false, child: Text('plain')),
      );
      expect(find.text('plain'), findsOneWidget);
      expect(find.byType(ShaderMask), findsNothing);
    });
  });

  group('InfoTile', () {
    testWidgets('renders text, icon and fires onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidgetApp(
        Scaffold(
          body: InfoTile(text: 'Info message', onTap: () => taps++),
        ),
      );
      expect(find.text('Info message'), findsOneWidget);
      expect(find.byIcon(Icons.info), findsOneWidget);
      await tester.tap(find.text('Info message'));
      await tester.pump();
      expect(taps, 1);
    });
  });

  group('CustomUnderlinedDropdown', () {
    testWidgets('shows hint and reports a selection', (tester) async {
      String? selected;
      await tester.pumpWidgetApp(
        Scaffold(
          body: CustomUnderlinedDropdown(
            hintText: 'Pick one',
            value: null,
            items: const ['One', 'Two'],
            onChanged: (v) => selected = v,
          ),
        ),
      );
      expect(find.text('Pick one'), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Two').last);
      await tester.pumpAndSettle();
      expect(selected, 'Two');
    });
  });

  group('CustomBottomNavigationBar', () {
    testWidgets('renders items and forwards taps', (tester) async {
      int? tapped;
      await tester.pumpWidgetApp(
        Scaffold(
          bottomNavigationBar: CustomBottomNavigationBar(
            currentIndex: 0,
            onTap: (i) => tapped = i,
            items: [
              BottomNavItem(icon: Icons.home, label: 'Home'),
              BottomNavItem(icon: Icons.person, label: 'Profile'),
            ],
          ),
        ),
      );
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      await tester.tap(find.text('Profile'));
      await tester.pump();
      expect(tapped, 1);
    });
  });

  group('FilterChipWidget', () {
    testWidgets('selected shows a check and fires onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidgetApp(
        FilterChipWidget(label: 'Parks', isSelected: true, onTap: () => taps++),
      );
      expect(find.text('Parks'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      await tester.tap(find.text('Parks'));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('unselected has no check', (tester) async {
      await tester.pumpWidgetApp(
        FilterChipWidget(label: 'Cafes', isSelected: false, onTap: () {}),
      );
      expect(find.byIcon(Icons.check), findsNothing);
    });
  });

  group('CommonMenuRow', () {
    testWidgets('renders label and forwards taps', (tester) async {
      var taps = 0;
      await tester.pumpWidgetApp(
        CommonMenuRow(
          icon: Icons.settings,
          label: 'Settings',
          onTap: () => taps++,
        ),
      );
      expect(find.text('Settings'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
      await tester.tap(find.text('Settings'));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('custom trailing replaces the chevron', (tester) async {
      await tester.pumpWidgetApp(
        const CommonMenuRow(label: 'Version', trailing: Text('1.0.0')),
      );
      expect(find.text('1.0.0'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
    });
  });

  group('ExpandableText', () {
    testWidgets('short text shows no toggle', (tester) async {
      await tester.pumpWidgetApp(
        const SizedBox(width: 300, child: ExpandableText('short')),
      );
      expect(find.text('short'), findsOneWidget);
      expect(find.text('showMore'), findsNothing);
    });

    testWidgets('long text toggles between show more and show less', (
      tester,
    ) async {
      final long = List.filled(40, 'word').join(' ');
      await tester.pumpWidgetApp(
        SizedBox(width: 220, child: ExpandableText(long)),
      );
      expect(find.text('showMore'), findsOneWidget);
      await tester.tap(find.text('showMore'));
      await tester.pump();
      expect(find.text('showLess'), findsOneWidget);
      await tester.tap(find.text('showLess'));
      await tester.pump();
      expect(find.text('showMore'), findsOneWidget);
    });
  });

  group('CommonChecklistTile', () {
    testWidgets('unchecked has no tick and fires onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidgetApp(
        Scaffold(
          body: CommonChecklistTile(
            value: false,
            text: 'Accept terms',
            onTap: () => taps++,
          ),
        ),
      );
      expect(find.text('Accept terms'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNothing);
      await tester.tap(find.text('Accept terms'));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('checked shows a tick', (tester) async {
      await tester.pumpWidgetApp(
        Scaffold(
          body: CommonChecklistTile(value: true, text: 'Done', onTap: () {}),
        ),
      );
      expect(find.byIcon(Icons.check), findsOneWidget);
    });
  });

  group('CommonArrowBackTitleWidget', () {
    testWidgets('renders title and fires back', (tester) async {
      var backs = 0;
      await tester.pumpWidgetApp(
        Scaffold(
          body: CommonArrowBackTitleWidget(
            title: 'Header',
            onBackPressed: () => backs++,
          ),
        ),
      );
      expect(find.text('Header'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();
      expect(backs, 1);
    });
  });
}
