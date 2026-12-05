import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_item_widget.dart';

import '../../../../helpers/profile_l10n.dart';

void main() {
  ListingModel listing({String? locality, String? summary}) => ListingModel(
    id: 'l1',
    title: 'Summer Fest',
    summary: summary ?? '<p>Fun <b>for all</b></p>',
    displayLocalityName: locality,
    eventStart: '2026-07-01T10:00:00Z',
  );

  testWidgets('shows title and html-stripped summary', (tester) async {
    await tester.pumpAppL10n(ListingItemWidget(listing: listing()));
    expect(find.textContaining('Summer Fest'), findsWidgets);
    expect(find.text('Fun for all'), findsOneWidget);
    expect(find.byIcon(Icons.place_outlined), findsNothing);
  });

  testWidgets('shows locality badge only when provided', (tester) async {
    await tester.pumpAppL10n(
      ListingItemWidget(listing: listing(locality: 'Musterstadt')),
    );
    expect(find.text('Musterstadt'), findsOneWidget);
    expect(find.byIcon(Icons.place_outlined), findsOneWidget);
  });

  testWidgets('empty locality name is treated as none', (tester) async {
    await tester.pumpAppL10n(ListingItemWidget(listing: listing(locality: '')));
    expect(find.byIcon(Icons.place_outlined), findsNothing);
  });

  testWidgets(
    'favourite button hidden when favourites disabled (default theme)',
    (tester) async {
      await tester.pumpAppL10n(ListingItemWidget(listing: listing()));
      expect(find.byIcon(Icons.favorite_border), findsNothing);
      expect(find.byIcon(Icons.favorite), findsNothing);
    },
  );

  testWidgets('tap invokes onTap', (tester) async {
    var taps = 0;
    await tester.pumpAppL10n(
      ListingItemWidget(listing: listing(), onTap: () => taps++),
    );
    await tester.tap(find.text('Fun for all'));
    await tester.pump();
    expect(taps, 1);
  });
}
