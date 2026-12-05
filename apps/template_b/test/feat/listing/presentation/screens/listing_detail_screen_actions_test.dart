import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/fav/data/models/response/toggle_fav_response_model.dart';
import 'package:template_b/feat/fav/data/repository/fav_repository_impl.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_detail_screen.dart';

import '../../../../helpers/listing_fixtures.dart';
import '../../../../helpers/listing_ui_helpers.dart';
import '../../../../helpers/screen_harness.dart';

ListingModel _full({Map<String, dynamic>? patch}) =>
    ListingModel().fromJson({...fullListingJson(), ...?patch});

void main() {
  setUpAll(initScreenHarness);

  late MockListingRepo repo;
  late MockFavRepo fav;
  setUp(() {
    repo = MockListingRepo();
    fav = MockFavRepo();
    when(
      () => repo.getListingById('l1'),
    ).thenAnswer((_) async => Right(_full(patch: {'isFavorite': false})));
    when(
      () => fav.addFavourite(any()),
    ).thenAnswer((_) async => Right(ToggleFavResponseModel(success: true)));
    when(
      () => fav.removeFavourite(any()),
    ).thenAnswer((_) async => Right(ToggleFavResponseModel(success: true)));
    when(
      () => fav.getFavourites(
        page: any(named: 'page'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => Left(Exception('skip')));
  });

  Future<void> pump(WidgetTester tester, {bool loggedIn = true}) async {
    await tester.pumpNamedScreen(
      const ListingDetailScreen(listingId: 'l1'),
      overrides: [
        listingRepoOverride(repo),
        favouritesEnabledOverride(),
        authOverride(loggedIn),
        favRepositoryProvider.overrideWithValue(fav),
      ],
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('favourite heart toggles on and off', (tester) async {
    mockDeviceCalendar(permitted: false);
    await pump(tester);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    verify(() => fav.addFavourite('l1')).called(1);
    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    verify(() => fav.removeFavourite('l1')).called(1);
  });

  testWidgets('guest favourite tap shows the sign-in prompt', (tester) async {
    mockDeviceCalendar(permitted: false);
    await pump(tester, loggedIn: false);
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    await tester.pump();
    expect(find.text('please_login_to_continue'), findsOneWidget);
    verifyNever(() => fav.addFavourite(any()));
  });

  testWidgets('already-in-calendar: confirm removal deletes the events', (
    tester,
  ) async {
    final cal = mockDeviceCalendar(withCalendar: true, existingEventId: 'l1');
    await pump(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byIcon(Icons.event_busy), findsOneWidget);
    await tester.tap(find.byIcon(Icons.event_busy));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('remove_from_calendar_confirm'), findsOneWidget);
    await tester.tap(find.text('ok'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(cal.methods, contains('deleteEvent'));
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('cancelling the removal confirmation keeps the events', (
    tester,
  ) async {
    final cal = mockDeviceCalendar(withCalendar: true, existingEventId: 'l1');
    await pump(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byIcon(Icons.event_busy));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('cancel'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(cal.methods, isNot(contains('deleteEvent')));
    expect(find.byIcon(Icons.event_busy), findsOneWidget);
  });
}
