import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/presentation/screens/creator_listings_screen.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_detail_screen.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_item_widget.dart';

import '../../../../helpers/listing_ui_helpers.dart';
import '../../../../helpers/screen_harness.dart';

ListingModel _l(String id) =>
    ListingModel(id: id, title: 'Event $id', summary: 'Sum $id');

void main() {
  setUpAll(() async {
    await initScreenHarness();
    registerListingUiFallbacks();
  });

  late MockListingRepo repo;
  setUp(() => repo = MockListingRepo());

  Future<(GoRouter, NamedRouteLog)> pump(
    WidgetTester tester,
    CreatorListingsScreenParams params,
  ) async {
    final log = NamedRouteLog();
    final router = await tester.pumpNamedScreen(
      CreatorListingsScreen(params: params),
      overrides: [listingRepoOverride(repo)],
      namedRoutes: {'listing_detail': '/listing_detail'},
      log: log,
    );
    await tester.pump();
    await tester.pump();
    return (router, log);
  }

  testWidgets('shows creator name, listings and filters by creator id', (
    tester,
  ) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('1'), _l('2')])));
    await pump(
      tester,
      CreatorListingsScreenParams(userId: 'u9', displayName: 'Jane Doe'),
    );
    expect(find.text('Jane Doe'), findsOneWidget);
    expect(find.text('profileListings'), findsOneWidget);
    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(find.byType(ListingItemWidget), findsNWidgets(2));
    final f = verify(
      () => repo.getListings(captureAny()),
    ).captured.cast<ListingFilterModel>();
    expect(f.any((x) => x.createdByUserId == 'u9'), isTrue);
  });

  testWidgets('falls back to generic title and renders avatar image', (
    tester,
  ) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('1')])));
    await pump(
      tester,
      CreatorListingsScreenParams(userId: 'u9', avatar: 'http://img/a.png'),
    );
    // name falls back to the (key) title string
    expect(find.text('profileScreenTitle'), findsWidgets);
    expect(find.byIcon(Icons.person), findsNothing);
  });

  testWidgets('empty list shows noResults', (tester) async {
    stubGetListings(repo, (_) => Right(listingPage([])));
    await pump(tester, CreatorListingsScreenParams(userId: 'u9'));
    expect(find.text('noResults'), findsWidgets);
  });

  testWidgets('tapping an item opens listing detail with its id', (
    tester,
  ) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('abc')])));
    final (router, log) = await pump(
      tester,
      CreatorListingsScreenParams(userId: 'u9', displayName: 'J'),
    );
    await tester.tap(find.text('Sum abc'));
    await tester.pump();
    await tester.pump();
    expect(router.currentLocation, '/listing_detail');
    final extra = log.extras['listing_detail'] as ListingDetailScreenParams;
    expect(extra.listingId, 'abc');
  });

  testWidgets('scroll to bottom loads next page', (tester) async {
    stubGetListings(
      repo,
      (f) => (f.page ?? 1) == 1
          ? Right(
              listingPage(
                [for (var i = 0; i < 8; i++) _l('a$i')],
                hasNext: true,
                total: 10,
              ),
            )
          : Right(listingPage([_l('b1'), _l('b2')], page: 2, total: 10)),
    );
    await pump(tester, CreatorListingsScreenParams(userId: 'u9'));
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
      await tester.pump();
      await tester.pump();
    }
    final pages = verify(
      () => repo.getListings(captureAny()),
    ).captured.cast<ListingFilterModel>().map((f) => f.page).toList();
    expect(pages, contains(2));
  });

  testWidgets('pull to refresh reloads first page', (tester) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('1')])));
    await pump(tester, CreatorListingsScreenParams(userId: 'u9'));
    clearInteractions(repo);
    await tester.fling(
      find.byType(Scrollable).last,
      const Offset(0, 400),
      1000,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    verify(() => repo.getListings(any())).called(greaterThanOrEqualTo(1));
  });
}
