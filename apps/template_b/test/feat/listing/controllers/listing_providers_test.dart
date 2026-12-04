import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/listing/controllers/listing_carousel_provider.dart';
import 'package:template_b/feat/listing/controllers/listing_detail_provider.dart';
import 'package:template_b/feat/listing/controllers/listing_provider.dart';
import 'package:template_b/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/data/models/listing_response_model.dart';
import 'package:template_b/feat/listing/data/models/vote_response_model.dart';
import 'package:template_b/feat/listing/data/repositories/listing_repository_impl.dart';
import 'package:template_b/feat/listing/domain/repositories/listing_repository.dart';
import 'package:template_b/feat/listing/state/listing_carousel_state.dart';
import 'package:template_b/feat/listing/state/listing_detail_state.dart';
import 'package:template_b/feat/listing/state/listing_state.dart';

import '../../../helpers/provider_container.dart';

class MockListingRepository extends Mock implements ListingRepository {}

ListingResponseModel _page(
  List<String> ids, {
  bool hasNext = false,
  int page = 1,
}) => ListingResponseModel(
  items: [for (final id in ids) ListingModel(id: id)],
  meta: ListingMetaModel(page: page, total: 10, hasNextPage: hasNext),
);

void main() {
  setUpAll(() => registerFallbackValue(ListingFilterModel()));

  late MockListingRepository repo;
  late ProviderContainer c;

  setUp(() {
    repo = MockListingRepository();
    c = makeContainer(
      overrides: [listingRepositoryProvider.overrideWithValue(repo)],
    );
  });

  group('ListingNotifier', () {
    const key = 'news_ctx';

    test('auto loads on build: loading -> data', () async {
      final completer = Completer<Either<Exception, ListingResponseModel>>();
      when(() => repo.getListings(any())).thenAnswer((_) => completer.future);
      final sub = c.listen(listingProviderFamily(key), (_, _) {});
      expect(sub.read().isLoading, isFalse);
      await pumpEventQueue();
      expect(sub.read().isLoading, isTrue);
      completer.complete(Right(_page(['a', 'b'], hasNext: true)));
      await pumpEventQueue();
      final s = sub.read();
      expect(s.isLoading, isFalse);
      expect(s.items.map((e) => e.id), ['a', 'b']);
      expect(s.hasNextPage, isTrue);
      expect(s.totalListings, 10);
      expect(s.currentPage, 1);
    });

    test('error path stores error string', () async {
      when(
        () => repo.getListings(any()),
      ).thenAnswer((_) async => Left(Exception('boom')));
      final sub = c.listen(listingProviderFamily(key), (_, _) {});
      await pumpEventQueue();
      expect(sub.read().isLoading, isFalse);
      expect(sub.read().error, contains('boom'));
      expect(sub.read().items, isEmpty);
    });

    test('thrown exception is caught', () async {
      when(() => repo.getListings(any())).thenThrow(StateError('bad'));
      final sub = c.listen(listingProviderFamily(key), (_, _) {});
      await pumpEventQueue();
      expect(sub.read().error, contains('bad'));
    });

    test('loadNextPage appends items and bumps page', () async {
      when(() => repo.getListings(any())).thenAnswer((inv) async {
        final f = inv.positionalArguments.first as ListingFilterModel;
        return Right(
          f.page == 2
              ? _page(['c'], hasNext: false, page: 2)
              : _page(['a', 'b'], hasNext: true),
        );
      });
      final sub = c.listen(listingProviderFamily(key), (_, _) {});
      await pumpEventQueue();
      await c
          .read(listingProviderFamily(key).notifier)
          .loadNextPage(categorySlug: 'news');
      final s = sub.read();
      expect(s.items.map((e) => e.id), ['a', 'b', 'c']);
      expect(s.currentPage, 2);
      expect(s.hasNextPage, isFalse);
      expect(s.isLoadingMore, isFalse);
      expect(c.read(listingFilterProviderFamily(key)).page, 2);
      expect(c.read(listingFilterProviderFamily(key)).categorySlug, 'news');
    });

    test('loadNextPage is a no-op without next page', () async {
      when(
        () => repo.getListings(any()),
      ).thenAnswer((_) async => Right(_page(['a'])));
      c.listen(listingProviderFamily(key), (_, _) {});
      await pumpEventQueue();
      clearInteractions(repo);
      await c.read(listingProviderFamily(key).notifier).loadNextPage();
      verifyNever(() => repo.getListings(any()));
    });

    test('loadNextPage error keeps items and sets error', () async {
      var calls = 0;
      when(() => repo.getListings(any())).thenAnswer((_) async {
        calls++;
        return calls == 1
            ? Right(_page(['a'], hasNext: true))
            : Left(Exception('nope'));
      });
      final sub = c.listen(listingProviderFamily(key), (_, _) {});
      await pumpEventQueue();
      await c.read(listingProviderFamily(key).notifier).loadNextPage();
      expect(sub.read().items.length, 1);
      expect(sub.read().isLoadingMore, isFalse);
      expect(sub.read().error, contains('nope'));
      expect(sub.read().currentPage, 1);
    });

    test('search resets page and sets filter', () async {
      when(
        () => repo.getListings(any()),
      ).thenAnswer((_) async => Right(_page(['a'])));
      final sub = c.listen(listingProviderFamily(key), (_, _) {});
      await pumpEventQueue();
      await c
          .read(listingProviderFamily(key).notifier)
          .search('hello', categorySlug: 'events', isSearch: true);
      final f = sub.read().filter;
      expect(f.search, 'hello');
      expect(f.page, 1);
      expect(f.categorySlug, 'events');
      expect(f.isSearch, isTrue);
      final captured = verify(() => repo.getListings(captureAny())).captured;
      expect((captured.last as ListingFilterModel).search, 'hello');
    });

    test('clearSearch removes only search', () async {
      when(
        () => repo.getListings(any()),
      ).thenAnswer((_) async => Right(_page(['a'])));
      final sub = c.listen(listingProviderFamily(key), (_, _) {});
      await pumpEventQueue();
      final n = c.read(listingProviderFamily(key).notifier);
      await n.search('x', categorySlug: 'events');
      await n.clearSearch();
      expect(sub.read().filter.search, isNull);
      expect(sub.read().filter.categorySlug, 'events');
    });

    test('refresh resets to page 1 and keeps search', () async {
      when(
        () => repo.getListings(any()),
      ).thenAnswer((_) async => Right(_page(['a'], hasNext: true)));
      final sub = c.listen(listingProviderFamily(key), (_, _) {});
      await pumpEventQueue();
      final n = c.read(listingProviderFamily(key).notifier);
      await n.search('q');
      await n.loadNextPage();
      await n.refresh(categorySlug: 'cat');
      expect(sub.read().filter.page, 1);
      expect(sub.read().filter.search, 'q');
      expect(sub.read().filter.categorySlug, 'cat');
    });

    test('updateFilter forces page 1', () async {
      when(
        () => repo.getListings(any()),
      ).thenAnswer((_) async => Right(_page(['a'])));
      c.listen(listingProviderFamily(key), (_, _) {});
      await pumpEventQueue();
      await c
          .read(listingProviderFamily(key).notifier)
          .updateFilter(ListingFilterModel(page: 7, limit: 3));
      expect(c.read(listingFilterProviderFamily(key)).page, 1);
      expect(c.read(listingFilterProviderFamily(key)).limit, 3);
    });

    test('different keys are isolated', () async {
      when(
        () => repo.getListings(any()),
      ).thenAnswer((_) async => Right(_page(['a'])));
      c.listen(listingProviderFamily('a'), (_, _) {});
      c.listen(listingProviderFamily('b'), (_, _) {});
      await pumpEventQueue();
      c
          .read(listingFilterProviderFamily('a').notifier)
          .updateFilter(ListingFilterModel(search: 'only-a'));
      expect(c.read(listingFilterProviderFamily('b')).search, isNull);
    });
  });

  group('ListingState', () {
    test('defaults and getters', () {
      final s = ListingState(filter: ListingFilterModel());
      expect(s.items, isEmpty);
      expect(s.hasNextPage, isFalse);
      expect(s.totalListings, 0);
      expect(s.currentPage, 1);
    });

    test('copyWith keeps unspecified; error cannot be cleared with null', () {
      final s = ListingState(filter: ListingFilterModel(), error: 'e');
      expect(s.copyWith(isLoading: true).error, 'e');
      // Current behaviour: passing error: null keeps the previous error.
      expect(s.copyWith(error: null).error, 'e');
    });
  });

  group('ListingDetailNotifier', () {
    const key = 'l1';
    ListingDetailState read() => c.read(listingDetailProvider(key));
    ListingDetailNotifier n() => c.read(listingDetailProvider(key).notifier);

    test('init loads by id and sets favorited from listing', () async {
      when(() => repo.getListingById('l1')).thenAnswer(
        (_) async => Right(ListingModel(id: 'l1', isFavorite: true)),
      );
      c.listen(listingDetailProvider(key), (_, _) {});
      expect(read().isEmpty, isTrue);
      final f = n().init('l1');
      expect(read().isLoading, isTrue);
      await f;
      expect(read().isLoading, isFalse);
      expect(read().listing!.id, 'l1');
      expect(read().isFavorited, isTrue);
      expect(read().isNotEmpty, isTrue);
    });

    test('init by slug uses slug endpoint', () async {
      when(
        () => repo.getListingBySlug('s'),
      ).thenAnswer((_) async => Right(ListingModel(id: 'x')));
      c.listen(listingDetailProvider(key), (_, _) {});
      await n().init('s', bySlug: true);
      verify(() => repo.getListingBySlug('s')).called(1);
      expect(read().listing!.id, 'x');
      expect(read().isFavorited, isFalse);
    });

    test('error stores message', () async {
      when(
        () => repo.getListingById(any()),
      ).thenAnswer((_) async => Left(Exception('fail')));
      c.listen(listingDetailProvider(key), (_, _) {});
      await n().fetchListing('l1');
      expect(read().isLoading, isFalse);
      expect(read().error, contains('fail'));
      expect(read().listing, isNull);
    });

    test('thrown exception stored as error', () async {
      when(() => repo.getListingById(any())).thenThrow(StateError('x'));
      c.listen(listingDetailProvider(key), (_, _) {});
      await n().fetchListing('l1');
      expect(read().error, contains('x'));
    });

    test('silent fetch does not flip isLoading', () async {
      when(
        () => repo.getListingById(any()),
      ).thenAnswer((_) async => Right(ListingModel(id: 'l1')));
      final states = <bool>[];
      c.listen(listingDetailProvider(key), (_, s) => states.add(s.isLoading));
      await n().fetchListing('l1', silent: true);
      expect(states.contains(true), isFalse);
    });

    test('setFavourite no-op without listing, updates otherwise', () async {
      c.listen(listingDetailProvider(key), (_, _) {});
      n().setFavourite(true);
      expect(read().isFavorited, isFalse);
      when(
        () => repo.getListingById(any()),
      ).thenAnswer((_) async => Right(ListingModel(id: 'l1')));
      await n().fetchListing('l1');
      n().setFavourite(true);
      expect(read().isFavorited, isTrue);
      expect(read().listing!.isFavorite, isTrue);
    });

    test('retry refetches', () async {
      when(
        () => repo.getListingById(any()),
      ).thenAnswer((_) async => Right(ListingModel(id: 'l1')));
      c.listen(listingDetailProvider(key), (_, _) {});
      await n().retry('l1');
      verify(() => repo.getListingById('l1')).called(1);
    });

    test('vote success refetches silently and returns true', () async {
      when(
        () => repo.castVote('l1', 'o1'),
      ).thenAnswer((_) async => Right(VoteResponseModel()));
      when(
        () => repo.getListingById('l1'),
      ).thenAnswer((_) async => Right(ListingModel(id: 'l1')));
      c.listen(listingDetailProvider(key), (_, _) {});
      expect(await n().vote('l1', 'o1'), isTrue);
      verify(() => repo.getListingById('l1')).called(1);
      expect(read().isVoting, isFalse);
      expect(read().listing!.id, 'l1');
    });

    test('vote failure returns false and does not refetch', () async {
      when(
        () => repo.castVote(any(), any()),
      ).thenAnswer((_) async => Left(Exception('no')));
      c.listen(listingDetailProvider(key), (_, _) {});
      expect(await n().vote('l1', 'o1'), isFalse);
      verifyNever(() => repo.getListingById(any()));
      expect(read().isVoting, isFalse);
    });

    test('vote ignored while already voting', () async {
      final completer = Completer<Either<Exception, VoteResponseModel>>();
      when(
        () => repo.castVote(any(), any()),
      ).thenAnswer((_) => completer.future);
      when(
        () => repo.getListingById(any()),
      ).thenAnswer((_) async => Right(ListingModel(id: 'l1')));
      c.listen(listingDetailProvider(key), (_, _) {});
      final first = n().vote('l1', 'o1');
      expect(read().isVoting, isTrue);
      expect(await n().vote('l1', 'o2'), isFalse);
      expect(await n().retractVote('l1'), isFalse);
      completer.complete(Right(VoteResponseModel()));
      expect(await first, isTrue);
      verify(() => repo.castVote(any(), any())).called(1);
    });

    test('retractVote success/failure', () async {
      when(
        () => repo.retractVote('l1'),
      ).thenAnswer((_) async => Right(VoteResponseModel()));
      when(
        () => repo.getListingById(any()),
      ).thenAnswer((_) async => Right(ListingModel(id: 'l1')));
      c.listen(listingDetailProvider(key), (_, _) {});
      expect(await n().retractVote('l1'), isTrue);
      when(
        () => repo.retractVote('l1'),
      ).thenAnswer((_) async => Left(Exception('x')));
      expect(await n().retractVote('l1'), isFalse);
    });

    test('reset clears state', () async {
      when(
        () => repo.getListingById(any()),
      ).thenAnswer((_) async => Right(ListingModel(id: 'l1')));
      c.listen(listingDetailProvider(key), (_, _) {});
      await n().fetchListing('l1');
      n().reset();
      expect(read().isEmpty, isTrue);
    });

    test(
      'detail error is not cleared by a later success (current behaviour)',
      () async {
        var calls = 0;
        when(() => repo.getListingById(any())).thenAnswer((_) async {
          calls++;
          return calls == 1
              ? Left(Exception('first'))
              : Right(ListingModel(id: 'l1'));
        });
        c.listen(listingDetailProvider(key), (_, _) {});
        await n().fetchListing('l1');
        await n().fetchListing('l1');
        expect(read().listing, isNotNull);
        // copyWith(error: null) keeps the old value.
        expect(read().error, contains('first'));
      },
    );
  });

  group('ListingDetailState', () {
    test('defaults', () {
      final s = ListingDetailState();
      expect(s.isLoading, isFalse);
      expect(s.isVoting, isFalse);
      expect(s.isInCalendar, isNull);
      expect(s.isCalendarBusy, isFalse);
      expect(s.isEmpty, isTrue);
    });

    test('copyWith', () {
      final s = ListingDetailState().copyWith(
        isInCalendar: true,
        isCalendarBusy: true,
        listing: ListingModel(id: 'a'),
      );
      expect(s.isInCalendar, isTrue);
      expect(s.isCalendarBusy, isTrue);
      expect(s.isNotEmpty, isTrue);
      expect(s.copyWith(isVoting: true).isInCalendar, isTrue);
    });
  });

  group('ListingCarouselNotifier', () {
    test('seed / setCurrentIndex / replaceImageAt', () {
      final p = listingCarouselProvider('x');
      c.listen(p, (_, _) {});
      expect(c.read(p).imageList, isEmpty);
      c.read(p.notifier).seed(['a', 'b']);
      c.read(p.notifier).setCurrentIndex(1);
      expect(c.read(p).currentIndex, 1);
      c.read(p.notifier).replaceImageAt(0, 'z');
      expect(c.read(p).imageList, ['z', 'b']);
      c.read(p.notifier).replaceImageAt(5, 'ignored');
      expect(c.read(p).imageList, ['z', 'b']);
    });

    test('scoped per listing id', () {
      c.listen(listingCarouselProvider('a'), (_, _) {});
      c.listen(listingCarouselProvider('b'), (_, _) {});
      c.read(listingCarouselProvider('a').notifier).seed(['1']);
      expect(c.read(listingCarouselProvider('b')).imageList, isEmpty);
    });

    test('state copyWith', () {
      const s = ListingCarouselState(currentIndex: 2, imageList: ['a']);
      expect(s.copyWith().currentIndex, 2);
      expect(s.copyWith(imageList: []).imageList, isEmpty);
    });
  });
}
