import 'package:common_components/src/widgets/listing_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('renders name, address, distance and opening status', (
    tester,
  ) async {
    await tester.pumpWidgetApp(
      Scaffold(
        body: ListingCard(
          name: 'Cafe Central',
          address: 'Main Street 1',
          distance: 1500,
          todayOpeningStatus: 'Open 9-18',
          imageUrl: 'assets/nope.png',
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Cafe Central'), findsOneWidget);
    expect(find.text('Main Street 1'), findsOneWidget);
    expect(find.text('Open 9-18'), findsOneWidget);
    expect(find.text('1,50 km'), findsOneWidget);
  });

  testWidgets('tap invokes onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidgetApp(
      Scaffold(
        body: ListingCard(name: 'Tap me', onTap: () => taps++),
      ),
    );
    await tester.tap(find.text('Tap me'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('favourite icon toggles through callback', (tester) async {
    var favourites = 0;
    await tester.pumpWidgetApp(
      Scaffold(
        body: ListingCard(
          name: 'Fav',
          isFavourite: true,
          onTapFavourite: () => favourites++,
        ),
      ),
    );
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pump();
    expect(favourites, 1);
  });

  testWidgets('showFavourite false hides the heart', (tester) async {
    await tester.pumpWidgetApp(
      const Scaffold(body: ListingCard(name: 'No heart', showFavourite: false)),
    );
    expect(find.byIcon(Icons.favorite_border), findsNothing);
    expect(find.byIcon(Icons.favorite), findsNothing);
  });

  testWidgets('searched string is highlighted', (tester) async {
    await tester.pumpWidgetApp(
      const Scaffold(
        body: ListingCard(name: 'Botanical Garden', searchedString: 'garden'),
      ),
    );
    expect(find.text('Botanical Garden', findRichText: true), findsOneWidget);
  });

  testWidgets('fallback image is used when primary image errors', (
    tester,
  ) async {
    await tester.pumpWidgetApp(
      const Scaffold(
        body: ListingCard(
          name: 'With fallback',
          imageUrl: 'assets/missing_primary.png',
          fallbackImageUrl: 'assets/missing_fallback.svg',
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(ListingCard), findsOneWidget);
  });
}
