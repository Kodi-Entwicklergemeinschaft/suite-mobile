import 'package:common_components/src/widgets/listing_swipeable_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  Widget host({
    String? imageUrl = '',
    String? fallbackImageUrl,
    String? location = 'Musterstadt',
    String title = 'Broken bike',
    String? description,
    String? dateRangeText,
    String? viewCountText,
    String statusText = 'Active',
    Color? statusColor,
    VoidCallback? onStatusTap,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
    VoidCallback? onTap,
    String? reviewNote,
    bool isRejectedStatus = false,
    String reviewNoteLabel = 'Note',
    String reviewNoteShowMoreLabel = 'Show comment',
  }) {
    return Scaffold(
      body: SingleChildScrollView(
        child: ListingSwipeableCard(
          imageUrl: imageUrl,
          fallbackImageUrl: fallbackImageUrl,
          location: location,
          title: title,
          description: description,
          dateRangeText: dateRangeText,
          viewCountText: viewCountText,
          statusText: statusText,
          statusColor: statusColor,
          onStatusTap: onStatusTap,
          onTap: onTap ?? () {},
          onEdit: onEdit,
          onDelete: onDelete ?? () {},
          reviewNote: reviewNote,
          isRejectedStatus: isRejectedStatus,
          reviewNoteLabel: reviewNoteLabel,
          reviewNoteShowMoreLabel: reviewNoteShowMoreLabel,
        ),
      ),
    );
  }

  testWidgets('renders the core content and taps the card', (tester) async {
    var taps = 0;
    await tester.pumpWidgetApp(
      host(
        onTap: () => taps++,
        description: 'Saddle needs fixing',
        dateRangeText: '1–2 May',
        viewCountText: 'Views: 3',
      ),
    );
    expect(find.text('Broken bike'), findsOneWidget);
    expect(find.text('Musterstadt'), findsOneWidget);
    expect(find.text('Saddle needs fixing'), findsOneWidget);
    expect(find.text('1–2 May'), findsOneWidget);
    expect(find.text('Views: 3'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    await tester.tap(find.text('Broken bike'));
    expect(taps, 1);
  });

  testWidgets('hides optional sections when empty', (tester) async {
    await tester.pumpWidgetApp(
      host(location: null, description: '', dateRangeText: ''),
    );
    expect(find.byIcon(Icons.place_outlined), findsNothing);
    expect(find.text('Active'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);
  });

  testWidgets('swipe reveals edit and delete actions', (tester) async {
    var edits = 0;
    var deletes = 0;
    await tester.pumpWidgetApp(
      host(onEdit: () => edits++, onDelete: () => deletes++),
    );
    await tester.drag(find.text('Broken bike'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(edits, 1);
    await tester.drag(find.text('Broken bike'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(deletes, 1);
  });

  testWidgets('omits the edit action when onEdit is null', (tester) async {
    await tester.pumpWidgetApp(host());
    await tester.drag(find.text('Broken bike'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('status pill is tappable when onStatusTap is set', (
    tester,
  ) async {
    var statusTaps = 0;
    await tester.pumpWidgetApp(host(onStatusTap: () => statusTaps++));
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
    await tester.tap(find.text('Active'));
    expect(statusTaps, 1);
  });

  testWidgets('rejection note opens a modal sheet and closes', (tester) async {
    await tester.pumpWidgetApp(
      host(
        statusText: 'Rejected',
        reviewNote: '  Please add more photos.  ',
        isRejectedStatus: true,
        reviewNoteLabel: 'Rejection reason',
      ),
    );
    expect(find.text('Show comment'), findsOneWidget);
    await tester.tap(find.text('Show comment'));
    await tester.pumpAndSettle();
    expect(find.text('Rejection reason'), findsOneWidget);
    expect(find.text('Please add more photos.'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('Please add more photos.'), findsNothing);
  });

  testWidgets('rejection note stays hidden when status is not rejected', (
    tester,
  ) async {
    await tester.pumpWidgetApp(
      host(reviewNote: 'secret', isRejectedStatus: false),
    );
    expect(find.text('Show comment'), findsNothing);
  });

  testWidgets('rejection note stays hidden for blank notes', (tester) async {
    await tester.pumpWidgetApp(host(reviewNote: '   ', isRejectedStatus: true));
    expect(find.text('Show comment'), findsNothing);
  });
}
