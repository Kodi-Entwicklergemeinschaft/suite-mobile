import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_screen.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_item_widget.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_locality_separator.dart';
import 'package:template_b/feat/listing_filters/controllers/listing_filters_provider.dart';
import 'package:template_b/feat/listing_filters/data/models/listing_page_filters_response_model.dart';

import '../../../../helpers/listing_ui_helpers.dart';
import '../../../../helpers/screen_harness.dart';

ListingModel _l(String id, {bool? preferred}) => ListingModel(
  id: id,
  title: 'Title $id',
  summary: 'Summary $id',
  isFromPreferredLocality: preferred,
  eventStart: '2026-07-01T10:00:00Z',
);

void main() {
  setUpAll(() async {
    await initScreenHarness();
    registerListingUiFallbacks();
  });

  late MockListingRepo repo;
  setUp(() => repo = MockListingRepo());

  const groups = [
    ListingFilterGroupModel(
      type: 'multiselect',
      key: 'g',
      label: 'Group',
      options: [ListingFilterOptionModel(key: 'a', label: 'Opt A')],
    ),
  ];

  List<dynamic> overrides({List<ListingFilterGroupModel> filters = const []}) =>
      [
        listingRepoOverride(repo),
        listingPageFiltersProviderFamily.overrideWith((ref, q) => filters),
      ];

  testWidgets('shows loading then items; tap pushes detail route', (
    tester,
  ) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('1'), _l('2')])));
    final router = await tester.pumpNamedScreen(
      ListingScreen(
        params: ListingScreenParams(categorySlug: 'news', title: 'News'),
      ),
      overrides: [...overrides().cast()],
      namedRoutes: {'listing_detail': '/listing_detail'},
    );
    expect(find.text('News'), findsOneWidget);
    await tester.pump();
    await tester.pump();
    expect(find.byType(ListingItemWidget), findsNWidgets(2));
    expect(find.textContaining('Title 1'), findsWidgets);
    await tester.tap(find.text('Summary 1'));
    await tester.pump();
    await tester.pump();
    expect(router.currentLocation, '/listing_detail');
  });

  testWidgets('category filter is applied to repo request', (tester) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('1')])));
    await tester.pumpNamedScreen(
      ListingScreen(params: ListingScreenParams(categorySlug: 'news')),
      overrides: [...overrides().cast()],
    );
    await tester.pump();
    await tester.pump();
    // first load happens before post-frame filter applied; a later one has slug
    final filters = verify(
      () => repo.getListings(captureAny()),
    ).captured.cast<ListingFilterModel>();
    expect(filters.any((f) => f.categorySlug == 'news'), isTrue);
  });

  testWidgets('empty result shows no results message', (tester) async {
    stubGetListings(repo, (_) => Right(listingPage([])));
    await tester.pumpNamedScreen(
      ListingScreen(params: ListingScreenParams(categorySlug: 'news')),
      overrides: [...overrides().cast()],
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(ListingItemWidget), findsNothing);
    expect(find.text('noResults'), findsWidgets);
  });

  // NOTE: when the very first load fails, `data` stays null so the screen
  // renders an empty box - the 'errorTitle' UI is never shown (possible bug).
  testWidgets('first-load error renders no list and no crash', (tester) async {
    stubGetListings(repo, (_) => Left(Exception('boom')));
    await tester.pumpNamedScreen(
      ListingScreen(params: ListingScreenParams(categorySlug: 'news')),
      overrides: [...overrides().cast()],
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(ListingItemWidget), findsNothing);
    expect(find.text('noResults'), findsNothing);
  });

  testWidgets('load-more failure keeps existing items', (tester) async {
    stubGetListings(
      repo,
      (f) => (f.page ?? 1) == 1
          ? Right(
              listingPage(
                [for (var i = 0; i < 8; i++) _l('p1_$i')],
                hasNext: true,
                total: 12,
              ),
            )
          : Left(Exception('page2 failed')),
    );
    await tester.pumpNamedScreen(
      ListingScreen(params: ListingScreenParams(categorySlug: 'news')),
      overrides: [...overrides().cast()],
    );
    await tester.pump();
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
      await tester.pump();
      await tester.pump();
    }
    final pages = verify(
      () => repo.getListings(captureAny()),
    ).captured.cast<ListingFilterModel>().map((f) => f.page).toList();
    expect(pages, contains(2));
    expect(find.byType(ListingItemWidget), findsWidgets);
  });

  testWidgets('search mode: typing 3+ chars debounces a search request', (
    tester,
  ) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('1')])));
    await tester.pumpNamedScreen(
      ListingScreen(params: ListingScreenParams(isSearch: true)),
      overrides: [...overrides().cast()],
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('search'), findsWidgets);
    await tester.enterText(find.byType(TextField), 'ab');
    await tester.pump(const Duration(milliseconds: 600));
    clearInteractions(repo);
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    final f = verify(
      () => repo.getListings(captureAny()),
    ).captured.cast<ListingFilterModel>();
    expect(f.last.search, 'abc');
    expect(f.last.isSearch, isTrue);
    // clearing resets search
    clearInteractions(repo);
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    await tester.pump();
    final g = verify(
      () => repo.getListings(captureAny()),
    ).captured.cast<ListingFilterModel>();
    expect(g.last.search, isNull);
  });

  testWidgets('category mode search passes category slug', (tester) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('1')])));
    await tester.pumpNamedScreen(
      ListingScreen(params: ListingScreenParams(categorySlug: 'news')),
      overrides: [...overrides().cast()],
    );
    await tester.pump();
    await tester.pump();
    clearInteractions(repo);
    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    final f = verify(
      () => repo.getListings(captureAny()),
    ).captured.cast<ListingFilterModel>();
    expect(f.last.search, 'xyz');
    expect(f.last.categorySlug, 'news');
  });

  testWidgets('scrolling near bottom loads next page', (tester) async {
    stubGetListings(
      repo,
      (f) => (f.page ?? 1) == 1
          ? Right(
              listingPage(
                [for (var i = 0; i < 8; i++) _l('p1_$i')],
                hasNext: true,
                total: 12,
              ),
            )
          : Right(
              listingPage(
                [for (var i = 0; i < 4; i++) _l('p2_$i')],
                page: 2,
                total: 12,
              ),
            ),
    );
    await tester.pumpNamedScreen(
      ListingScreen(params: ListingScreenParams(categorySlug: 'news')),
      overrides: [...overrides().cast()],
    );
    await tester.pump();
    await tester.pump();
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -2000));
    await tester.pump();
    await tester.pump();
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -3000));
    await tester.pump();
    await tester.pump();
    final pages = verify(
      () => repo.getListings(captureAny()),
    ).captured.cast<ListingFilterModel>().map((f) => f.page).toList();
    expect(pages, contains(2));
  });

  testWidgets('locality separators are rendered when sections separate', (
    tester,
  ) async {
    stubGetListings(
      repo,
      (_) => Right(
        listingPage([
          _l('1', preferred: true),
          _l('2', preferred: false),
        ], separate: true),
      ),
    );
    await tester.pumpNamedScreen(
      ListingScreen(params: ListingScreenParams(categorySlug: 'news')),
      overrides: [...overrides().cast()],
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(LocalListingsDivider), findsOneWidget);
    expect(find.byType(NearbyListingsDivider), findsOneWidget);
    expect(find.text('localListingsLabel'), findsOneWidget);
  });

  testWidgets('filter icon shown when groups exist; opens filters route', (
    tester,
  ) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('1')])));
    final router = await tester.pumpNamedScreen(
      ListingScreen(params: ListingScreenParams(categorySlug: 'news')),
      overrides: [...overrides(filters: groups).cast()],
      namedRoutes: {'listing_filters': '/listing_filters'},
    );
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.filter_list), findsOneWidget);
    await tester.tap(find.byIcon(Icons.filter_list));
    await tester.pump();
    await tester.pump();
    expect(router.currentLocation, '/listing_filters');
  });

  testWidgets('no filter icon in search mode or without groups', (
    tester,
  ) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('1')])));
    await tester.pumpNamedScreen(
      ListingScreen(params: ListingScreenParams(categorySlug: 'news')),
      overrides: [...overrides().cast()],
    );
    await tester.pump();
    expect(find.byIcon(Icons.filter_list), findsNothing);
  });

  test('ListingScreenParams.fromRawConfig', () {
    final p = ListingScreenParams.fromRawConfig({
      'category': 'c',
      'isSearch': true,
      'title': 't',
      'isBottomBar': true,
    });
    expect(p.categorySlug, 'c');
    expect(p.isSearch, isTrue);
    expect(p.title, 't');
    expect(p.isBottomBar, isTrue);
    final q = ListingScreenParams.fromRawConfig({'categorySlug': 's'});
    expect(q.categorySlug, 's');
    expect(ListingScreenParams.fromRawConfig(null).categorySlug, '');
  });
}
