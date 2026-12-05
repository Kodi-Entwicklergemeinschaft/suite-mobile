import 'package:common_components/common_components.dart' show CommonShimmer;
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_detail_screen.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_screen.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_item_widget.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_locality_separator.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_widget.dart';

import '../../../../helpers/listing_ui_helpers.dart';
import '../../../../helpers/screen_harness.dart';

ListingModel _l(String id, {bool? preferred, String? hero, String? fb}) =>
    ListingModel(
      id: id,
      title: 'Item $id',
      summary: 'Sum $id',
      isFromPreferredLocality: preferred,
      heroImageUrl: hero,
      categoryFallbackImage: fb,
    );

void main() {
  setUpAll(() async {
    await initScreenHarness();
    registerListingUiFallbacks();
  });

  late MockListingRepo repo;
  setUp(() => repo = MockListingRepo());

  Future<(GoRouter, NamedRouteLog)> pump(
    WidgetTester tester,
    ListingWidget w,
  ) async {
    final log = NamedRouteLog();
    final router = await tester.pumpNamedScreen(
      Scaffold(body: SingleChildScrollView(child: w)),
      overrides: [listingRepoOverride(repo)],
      namedRoutes: {'listing_detail': '/d', 'category': '/c'},
      log: log,
    );
    return (router, log);
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
    await tester.pump();
  }

  testWidgets('vertical: shimmer then items limited to maxItems + see all', (
    tester,
  ) async {
    stubGetListings(
      repo,
      (_) =>
          Right(listingPage([for (var i = 0; i < 5; i++) _l('$i')], total: 5)),
    );
    final (router, log) = await pump(
      tester,
      const ListingWidget(
        categorySlug: 'news',
        title: 'News',
        description: 'Latest news',
      ),
    );
    await settle(tester);
    expect(find.text('News'), findsOneWidget);
    expect(find.text('Latest news'), findsOneWidget);
    expect(find.byType(ListingItemWidget), findsNWidgets(3));
    expect(find.text('seeAll'), findsOneWidget);

    await tester.tap(find.text('seeAll'));
    await tester.pump();
    await tester.pump();
    expect(router.currentLocation, '/c');
    final p = log.extras['category'] as ListingScreenParams;
    expect(p.categorySlug, 'news');
    expect(p.title, 'News');
  });

  testWidgets('loading shows shimmer placeholders (vertical + horizontal)', (
    tester,
  ) async {
    when(() => repo.getListings(any())).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(seconds: 1));
      return Right(listingPage([_l('1')]));
    });
    await pump(tester, const ListingWidget(categorySlug: 'news', maxItems: 2));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CommonShimmer), findsNWidgets(2));
    expect(find.byType(ListingItemWidget), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(CommonShimmer), findsNothing);
  });

  testWidgets('horizontal loading shimmer', (tester) async {
    when(() => repo.getListings(any())).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(seconds: 1));
      return Right(listingPage([_l('1')]));
    });
    await pump(
      tester,
      const ListingWidget(
        categorySlug: 'news',
        maxItems: 3,
        orientation: Axis.horizontal,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(CommonShimmer), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(CommonShimmer), findsNothing);
  });

  testWidgets('vertical: item tap opens detail by default', (tester) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('7')])));
    final (router, log) = await pump(
      tester,
      const ListingWidget(categorySlug: 'news'),
    );
    await settle(tester);
    expect(find.text('seeAll'), findsNothing);
    await tester.tap(find.text('Sum 7'));
    await tester.pump();
    await tester.pump();
    expect(router.currentLocation, '/d');
    expect(
      (log.extras['listing_detail'] as ListingDetailScreenParams).listingId,
      '7',
    );
  });

  testWidgets('custom callbacks override navigation', (tester) async {
    stubGetListings(
      repo,
      (_) =>
          Right(listingPage([for (var i = 0; i < 5; i++) _l('$i')], total: 9)),
    );
    ListingModel? tapped;
    var more = 0;
    final (router, _) = await pump(
      tester,
      ListingWidget(
        categorySlug: 'news',
        title: 'T',
        maxItems: 2,
        onListingTap: (l) => tapped = l,
        onMoreTap: () => more++,
      ),
    );
    await settle(tester);
    expect(find.byType(ListingItemWidget), findsNWidgets(2));
    await tester.tap(find.text('Sum 1'));
    await tester.tap(find.text('seeAll'));
    await tester.pump();
    expect(tapped?.id, '1');
    expect(more, 1);
    expect(router.currentLocation, '/');
  });

  testWidgets('initialFilter is used for the request', (tester) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('1')])));
    await pump(
      tester,
      ListingWidget(
        categorySlug: 'news',
        initialFilter: ListingFilterModel(categorySlug: 'custom'),
      ),
    );
    await settle(tester);
    final f = verify(
      () => repo.getListings(captureAny()),
    ).captured.cast<ListingFilterModel>();
    expect(f.any((x) => x.categorySlug == 'custom'), isTrue);
  });

  testWidgets('error state shows error icon', (tester) async {
    stubGetListings(repo, (_) => Left(Exception('x')));
    await pump(tester, const ListingWidget(categorySlug: 'news'));
    await settle(tester);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('empty state shows inbox icon', (tester) async {
    stubGetListings(repo, (_) => Right(listingPage([])));
    await pump(tester, const ListingWidget(categorySlug: 'news'));
    await settle(tester);
    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
  });

  testWidgets('horizontal: compact cards, see all in header', (tester) async {
    stubGetListings(
      repo,
      (_) => Right(
        listingPage([
          _l('1', hero: 'http://img/h.png', fb: 'http://img/f.png'),
          _l('2', fb: 'http://img/f.png'),
          _l('3'),
          _l('4'),
        ], total: 4),
      ),
    );
    ListingModel? tapped;
    await pump(
      tester,
      ListingWidget(
        categorySlug: 'news',
        title: 'Row',
        orientation: Axis.horizontal,
        maxItems: 3,
        onListingTap: (l) => tapped = l,
      ),
    );
    // horizontal shimmer while loading
    await settle(tester);
    expect(find.byType(ListingItemWidget), findsNothing);
    expect(find.text('Item 1'), findsOneWidget);
    expect(find.text('seeAll'), findsOneWidget);
    await tester.tap(find.text('Item 1'));
    await tester.pump();
    expect(tapped?.id, '1');
  });

  testWidgets('horizontal without overflow hides see all', (tester) async {
    stubGetListings(repo, (_) => Right(listingPage([_l('1')])));
    await pump(
      tester,
      const ListingWidget(
        categorySlug: 'news',
        title: 'Row',
        orientation: Axis.horizontal,
      ),
    );
    await settle(tester);
    expect(find.text('seeAll'), findsNothing);
  });

  testWidgets('vertical list renders locality separators', (tester) async {
    stubGetListings(
      repo,
      (_) => Right(
        listingPage([
          _l('1', preferred: true),
          _l('2', preferred: false),
        ], separate: true),
      ),
    );
    await pump(tester, const ListingWidget(categorySlug: 'news'));
    await settle(tester);
    expect(find.byType(LocalListingsDivider), findsOneWidget);
    expect(find.byType(NearbyListingsDivider), findsOneWidget);
  });
}
