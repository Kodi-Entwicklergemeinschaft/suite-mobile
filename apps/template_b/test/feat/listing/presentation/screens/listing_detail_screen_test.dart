import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/presentation/screens/creator_listings_screen.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_detail_screen.dart';

import '../../../../helpers/listing_fixtures.dart';
import '../../../../helpers/listing_ui_helpers.dart';
import '../../../../helpers/screen_harness.dart';

ListingModel _full({String id = 'l1', Map<String, dynamic>? patch}) =>
    ListingModel().fromJson({...fullListingJson(id: id), ...?patch});

void main() {
  setUpAll(initScreenHarness);

  late MockListingRepo repo;
  setUp(() => repo = MockListingRepo());

  Future<(GoRouter, NamedRouteLog)> pump(
    WidgetTester tester, {
    bool bySlug = false,
    String id = 'l1',
  }) async {
    final log = NamedRouteLog();
    final router = await tester.pumpNamedScreen(
      ListingDetailScreen(listingId: id, bySlug: bySlug),
      overrides: [listingRepoOverride(repo)],
      namedRoutes: {
        'creator_listings': '/creator_listings',
        'common_pdf_viewer': '/pdf',
      },
      log: log,
    );
    return (router, log);
  }

  testWidgets('loading indicator while the request is pending', (tester) async {
    mockDeviceCalendar();
    when(() => repo.getListingById(any())).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(seconds: 1));
      return Right(_full());
    });
    await pump(tester);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Title'), findsWidgets);
  });

  testWidgets('renders full listing content', (tester) async {
    mockDeviceCalendar(permitted: false);
    when(
      () => repo.getListingById('l1'),
    ).thenAnswer((_) async => Right(_full()));
    await pump(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Title'), findsWidgets);
    expect(find.text('01.01.2026'), findsOneWidget); // publishAt
    expect(find.text('Tag'), findsOneWidget);
    expect(find.text('tags'), findsOneWidget);
    expect(find.byIcon(Icons.share), findsOneWidget);
    expect(find.byIcon(Icons.calendar_month), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Display'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Display'), findsWidgets);
  });

  testWidgets('bySlug uses the slug endpoint', (tester) async {
    mockDeviceCalendar();
    when(
      () => repo.getListingBySlug('my-slug'),
    ).thenAnswer((_) async => Right(_full()));
    await pump(tester, bySlug: true, id: 'my-slug');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    verify(() => repo.getListingBySlug('my-slug')).called(1);
    verifyNever(() => repo.getListingById(any()));
  });

  testWidgets('error state shows retry; retry refetches', (tester) async {
    when(
      () => repo.getListingById('l1'),
    ).thenAnswer((_) async => Left(Exception('nope')));
    await pump(tester);
    await tester.pump();
    await tester.pump();
    expect(find.text('errorTitle'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('retryButton'), findsOneWidget);
    await tester.tap(find.text('retryButton'));
    await tester.pump();
    await tester.pump();
    verify(() => repo.getListingById('l1')).called(2);
  });

  // Possible bug: ListingDetailState.copyWith(error: null) cannot clear the
  // error, so a successful retry still renders the error screen.
  testWidgets('retry that succeeds still shows error (copyWith bug)', (
    tester,
  ) async {
    mockDeviceCalendar();
    var calls = 0;
    when(() => repo.getListingById('l1')).thenAnswer((_) async {
      calls++;
      return calls == 1 ? Left(Exception('nope')) : Right(_full());
    });
    await pump(tester);
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('retryButton'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('errorTitle'), findsOneWidget);
  });

  testWidgets('share icon triggers native share with listing text', (
    tester,
  ) async {
    mockDeviceCalendar(permitted: false);
    final share = mockSharePlus();
    when(
      () => repo.getListingById('l1'),
    ).thenAnswer((_) async => Right(_full()));
    await pump(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byIcon(Icons.share));
    await tester.pump();
    expect(share.methods, contains('share'));
    final text =
        share.calls.firstWhere((c) => c.method == 'share').arguments as Map;
    expect(text['text'], contains('Title'));
    expect(text['text'], contains('http://w'));
  });

  testWidgets('calendar action hidden without permission result then add', (
    tester,
  ) async {
    final cal = mockDeviceCalendar(permitted: true);
    when(
      () => repo.getListingById('l1'),
    ).thenAnswer((_) async => Right(_full()));
    await pump(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // check still in flight -> action hidden
    expect(find.byIcon(Icons.calendar_month), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byIcon(Icons.calendar_month), findsOneWidget);
    expect(cal.methods, contains('hasPermissions'));
    await tester.tap(find.byIcon(Icons.calendar_month));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(cal.methods, contains('retrieveCalendars'));
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('no calendar action when listing cannot be added', (
    tester,
  ) async {
    mockDeviceCalendar();
    when(
      () => repo.getListingById('l1'),
    ).thenAnswer((_) async => Right(_full(patch: {'addToCalendar': false})));
    await pump(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.calendar_month), findsNothing);
    expect(find.byIcon(Icons.event_busy), findsNothing);
  });

  testWidgets('created-by tap opens creator listings with params', (
    tester,
  ) async {
    mockDeviceCalendar(permitted: false);
    when(
      () => repo.getListingById('l1'),
    ).thenAnswer((_) async => Right(_full()));
    final (router, log) = await pump(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -900),
    );
    await tester.pump();
    await tester.tap(find.text('Display'));
    await tester.pump();
    await tester.pump();
    expect(router.currentLocation, '/creator_listings');
    final p = log.extras['creator_listings'] as CreatorListingsScreenParams;
    expect(p.userId, 'u1');
  });

  testWidgets('listing without optional parts renders minimal layout', (
    tester,
  ) async {
    mockDeviceCalendar();
    when(
      () => repo.getListingById('min'),
    ).thenAnswer((_) async => Right(ListingModel(id: 'min', title: 'Minimal')));
    await pump(tester, id: 'min');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Minimal'), findsWidgets);
    expect(find.text('tags'), findsNothing);
    expect(find.byIcon(Icons.calendar_month), findsNothing);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
  });

  test('ListingDetailScreenParams.fromRawConfig', () {
    final p = ListingDetailScreenParams.fromRawConfig({
      'listingId': 'x',
      'bySlug': true,
    });
    expect(p.listingId, 'x');
    expect(p.bySlug, isTrue);
    final q = ListingDetailScreenParams.fromRawConfig(null);
    expect(q.listingId, '');
    expect(q.bySlug, isFalse);
  });
}
