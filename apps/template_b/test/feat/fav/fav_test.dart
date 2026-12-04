import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/fav/controller/fav_controller.dart';
import 'package:template_b/feat/fav/data/models/response/get_favourites_response_model.dart';
import 'package:template_b/feat/fav/data/models/response/toggle_fav_response_model.dart';
import 'package:template_b/feat/fav/data/repository/fav_repository_impl.dart';
import 'package:template_b/feat/fav/data/service/fav_service.dart';
import 'package:template_b/feat/fav/domain/repository/fav_repository.dart';
import 'package:template_b/feat/fav/domain/usecase/fav_usecase.dart';
import 'package:template_b/feat/fav/state/fav_state.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';

import '../../helpers/mocks.dart';
import '../../helpers/provider_container.dart';
import '../../helpers/small_features_fakes.dart';

class MockFavService extends Mock implements FavService {}

class MockFavRepo extends Mock implements FavRepository {}

class MockGetFav extends Mock implements GetFavouritesUsecase {}

class MockAddFav extends Mock implements AddFavouriteUsecase {}

class MockRemoveFav extends Mock implements RemoveFavouriteUsecase {}

ListingModel listing(String id) => ListingModel(id: id, title: 't$id');

GetFavouritesResponseModel page(List<String> ids, {bool next = false}) =>
    GetFavouritesResponseModel(
      items: ids.map(listing).toList(),
      meta: GetFavouritesMeta(hasNextPage: next),
    );

void main() {
  group('models', () {
    test('ToggleFavResponseModel', () {
      final m = ToggleFavResponseModel().fromJson({
        'success': true,
        'message': 'm',
      });
      expect(m.toJson(), {'success': true, 'message': 'm'});
      final e = ToggleFavResponseModel().fromJson({});
      expect(e.success, isNull);
      expect(
        () => ToggleFavResponseModel().fromJson({'success': 1}),
        throwsA(isA<TypeError>()),
      );
    });

    test('GetFavouritesMeta round trip', () {
      final json = {
        'page': 1,
        'limit': 20,
        'total': 3,
        'totalPages': 1,
        'hasNextPage': true,
        'hasPreviousPage': false,
      };
      expect(GetFavouritesMeta().fromJson(json).toJson(), json);
      expect(GetFavouritesMeta().fromJson({}).hasNextPage, isNull);
    });

    test('GetFavouritesResponseModel parses nested data', () {
      final m = GetFavouritesResponseModel().fromJson({
        'success': true,
        'message': 'm',
        'data': {
          'items': [
            {'id': 'a', 'title': 'A'},
            {'id': 'b'},
          ],
          'meta': {'hasNextPage': true, 'page': 2},
        },
      });
      expect(m.success, true);
      expect(m.items, hasLength(2));
      expect(m.items!.first.id, 'a');
      expect(m.meta?.page, 2);
      expect(m.hasNextPage, isTrue);
      final out = m.toJson();
      expect(((out['data'] as Map)['items'] as List), hasLength(2));
    });

    test('GetFavouritesResponseModel missing data', () {
      final m = GetFavouritesResponseModel().fromJson({'success': false});
      expect(m.items, isNull);
      expect(m.meta, isNull);
      expect(m.hasNextPage, isFalse);
    });

    test('GetFavouritesResponseModel null data value', () {
      final m = GetFavouritesResponseModel().fromJson({'data': null});
      expect(m.items, isNull);
    });

    test('GetFavouritesResponseModel wrong type for data throws', () {
      expect(
        () => GetFavouritesResponseModel().fromJson({'data': 'x'}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('FavState', () {
    test('defaults', () {
      const s = FavState();
      expect(s.isLoading, isFalse);
      expect(s.isLoadingMore, isFalse);
      expect(s.error, isNull);
      expect(s.items, isEmpty);
      expect(s.currentPage, 1);
      expect(s.hasNextPage, isFalse);
      expect(s.overrides, isEmpty);
    });

    test('copyWith keeps values but clears error', () {
      final s = const FavState(
        error: 'e',
        currentPage: 3,
      ).copyWith(isLoading: true);
      expect(s.isLoading, isTrue);
      expect(s.currentPage, 3);
      expect(s.error, isNull);
    });

    test('isFavorite uses override then fallback', () {
      const s = FavState(overrides: {'a': false});
      expect(s.isFavorite('a', true), isFalse);
      expect(s.isFavorite('b', true), isTrue);
    });
  });

  group('FavService', () {
    late MockApiHelper api;
    late FavService service;
    setUp(() {
      api = MockApiHelper();
      service = FavService(apiHelper: api);
    });

    test('addFavourite POSTs to listing favorite path', () async {
      final r = ToggleFavResponseModel(success: true);
      when(
        () => api.postRequest<ToggleFavResponseModel>(
          path: any(named: 'path'),
          create: any(named: 'create'),
        ),
      ).thenAnswer((_) async => Right(r));
      final res = await service.addFavourite('L1');
      expect(res.getOrElse(() => throw 'x'), same(r));
      final c = verify(
        () => api.postRequest<ToggleFavResponseModel>(
          path: captureAny(named: 'path'),
          create: captureAny(named: 'create'),
        ),
      ).captured;
      expect(
        c[0],
        '${ApiEndpoints.favouriteBase}/L1${ApiEndpoints.favouriteSuffix}',
      );
      expect((c[1] as Function)(), isA<ToggleFavResponseModel>());
    });

    test('removeFavourite DELETEs and propagates Left', () async {
      final err = Exception('x');
      when(
        () => api.deleteRequest<ToggleFavResponseModel>(
          path: any(named: 'path'),
          create: any(named: 'create'),
        ),
      ).thenAnswer((_) async => Left(err));
      final res = await service.removeFavourite('L2');
      expect(res, Left<Exception, ToggleFavResponseModel>(err));
      final c = verify(
        () => api.deleteRequest<ToggleFavResponseModel>(
          path: captureAny(named: 'path'),
          create: any(named: 'create'),
        ),
      ).captured;
      expect(
        c[0],
        '${ApiEndpoints.favouriteBase}/L2${ApiEndpoints.favouriteSuffix}',
      );
    });

    test('getFavourites sends stringified page and limit', () async {
      final r = GetFavouritesResponseModel();
      when(
        () => api.getRequest<GetFavouritesResponseModel>(
          path: any(named: 'path'),
          params: any(named: 'params'),
          create: any(named: 'create'),
        ),
      ).thenAnswer((_) async => Right(r));
      await service.getFavourites(page: 2, limit: 5);
      final c = verify(
        () => api.getRequest<GetFavouritesResponseModel>(
          path: captureAny(named: 'path'),
          params: captureAny(named: 'params'),
          create: captureAny(named: 'create'),
        ),
      ).captured;
      expect(c, contains(ApiEndpoints.getFavourites));
      expect(c, contains(equals({'page': '2', 'limit': '5'})));
      expect(
        c.whereType<Function>().single(),
        isA<GetFavouritesResponseModel>(),
      );
    });

    test('getFavourites defaults to page 1 limit 20', () async {
      when(
        () => api.getRequest<GetFavouritesResponseModel>(
          path: any(named: 'path'),
          params: any(named: 'params'),
          create: any(named: 'create'),
        ),
      ).thenAnswer((_) async => Right(GetFavouritesResponseModel()));
      await service.getFavourites();
      final c = verify(
        () => api.getRequest<GetFavouritesResponseModel>(
          path: any(named: 'path'),
          params: captureAny(named: 'params'),
          create: any(named: 'create'),
        ),
      ).captured;
      expect(c.single, {'page': '1', 'limit': '20'});
    });
  });

  group('FavRepositoryImpl / usecases', () {
    test('repo delegates all three calls', () async {
      final s = MockFavService();
      final repo = FavRepositoryImpl(s);
      final t = ToggleFavResponseModel(success: true);
      final g = GetFavouritesResponseModel();
      when(() => s.addFavourite('1')).thenAnswer((_) async => Right(t));
      when(() => s.removeFavourite('1')).thenAnswer((_) async => Right(t));
      when(
        () => s.getFavourites(page: 3, limit: 7),
      ).thenAnswer((_) async => Right(g));
      expect((await repo.addFavourite('1')).getOrElse(() => throw 'x'), t);
      expect((await repo.removeFavourite('1')).getOrElse(() => throw 'x'), t);
      expect(
        (await repo.getFavourites(
          page: 3,
          limit: 7,
        )).getOrElse(() => throw 'x'),
        g,
      );
    });

    test('usecases delegate and propagate errors', () async {
      final r = MockFavRepo();
      final err = Exception('e');
      when(() => r.addFavourite(any())).thenAnswer((_) async => Left(err));
      when(() => r.removeFavourite(any())).thenAnswer((_) async => Left(err));
      when(
        () => r.getFavourites(
          page: any(named: 'page'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((_) async => Left(err));
      expect(
        await AddFavouriteUsecase(r)('x'),
        Left<Exception, ToggleFavResponseModel>(err),
      );
      expect(
        await RemoveFavouriteUsecase(r)('x'),
        Left<Exception, ToggleFavResponseModel>(err),
      );
      expect(
        await GetFavouritesUsecase(r)(page: 4),
        Left<Exception, GetFavouritesResponseModel>(err),
      );
      verify(() => r.getFavourites(page: 4, limit: 20)).called(1);
    });

    test('provider chain resolves from service override', () async {
      final s = MockFavService();
      when(
        () => s.getFavourites(
          page: any(named: 'page'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((_) async => Right(page(['a'])));
      final c = makeContainer(
        overrides: [favServiceProvider.overrideWithValue(s)],
      );
      final r = await c.read(getFavouritesUsecaseProvider)();
      expect(r.getOrElse(() => throw 'x').items, hasLength(1));
    });
  });

  group('FavController', () {
    late MockGetFav get;
    late MockAddFav add;
    late MockRemoveFav remove;

    ProviderContainer build({bool loggedIn = true}) => makeContainer(
      overrides: [
        getFavouritesUsecaseProvider.overrideWithValue(get),
        addFavouriteUsecaseProvider.overrideWithValue(add),
        removeFavouriteUsecaseProvider.overrideWithValue(remove),
        authStateProvider.overrideWith(() => FakeAuthNotifier(loggedIn)),
      ],
    );

    setUp(() {
      get = MockGetFav();
      add = MockAddFav();
      remove = MockRemoveFav();
    });

    test('loadFavourites: loading -> data', () async {
      final completer =
          Completer<Either<Exception, GetFavouritesResponseModel>>();
      when(() => get(page: 1)).thenAnswer((_) => completer.future);
      final c = build();
      final f = c.read(favControllerProvider.notifier).loadFavourites();
      expect(c.read(favControllerProvider).isLoading, isTrue);
      completer.complete(Right(page(['a', 'b'], next: true)));
      await f;
      final s = c.read(favControllerProvider);
      expect(s.isLoading, isFalse);
      expect(s.items.map((e) => e.id), ['a', 'b']);
      expect(s.hasNextPage, isTrue);
      expect(s.currentPage, 1);
    });

    test('loadFavourites: null items become empty list', () async {
      when(
        () => get(page: 1),
      ).thenAnswer((_) async => Right(GetFavouritesResponseModel()));
      final c = build();
      await c.read(favControllerProvider.notifier).loadFavourites();
      expect(c.read(favControllerProvider).items, isEmpty);
      expect(c.read(favControllerProvider).hasNextPage, isFalse);
    });

    test('loadFavourites: error sets error and stops loading', () async {
      when(() => get(page: 1)).thenAnswer((_) async => Left(Exception('boom')));
      final c = build();
      await c.read(favControllerProvider.notifier).loadFavourites();
      final s = c.read(favControllerProvider);
      expect(s.isLoading, isFalse);
      expect(s.error, contains('boom'));
    });

    test('loadMore does nothing without next page', () async {
      final c = build();
      await c.read(favControllerProvider.notifier).loadMore();
      verifyNever(() => get(page: any(named: 'page')));
    });

    test('loadMore appends items and advances page', () async {
      when(
        () => get(page: 1),
      ).thenAnswer((_) async => Right(page(['a'], next: true)));
      when(
        () => get(page: 2),
      ).thenAnswer((_) async => Right(page(['b'], next: false)));
      final c = build();
      final n = c.read(favControllerProvider.notifier);
      await n.loadFavourites();
      await n.loadMore();
      final s = c.read(favControllerProvider);
      expect(s.items.map((e) => e.id), ['a', 'b']);
      expect(s.currentPage, 2);
      expect(s.hasNextPage, isFalse);
      expect(s.isLoadingMore, isFalse);
    });

    test('loadMore is ignored while already loading more', () async {
      when(
        () => get(page: 1),
      ).thenAnswer((_) async => Right(page(['a'], next: true)));
      final completer =
          Completer<Either<Exception, GetFavouritesResponseModel>>();
      when(() => get(page: 2)).thenAnswer((_) => completer.future);
      final c = build();
      final n = c.read(favControllerProvider.notifier);
      await n.loadFavourites();
      final first = n.loadMore();
      await n.loadMore();
      verify(() => get(page: 2)).called(1);
      completer.complete(Right(page(['b'])));
      await first;
    });

    test('loadMore error keeps items and sets error', () async {
      when(
        () => get(page: 1),
      ).thenAnswer((_) async => Right(page(['a'], next: true)));
      when(() => get(page: 2)).thenAnswer((_) async => Left(Exception('late')));
      final c = build();
      final n = c.read(favControllerProvider.notifier);
      await n.loadFavourites();
      await n.loadMore();
      final s = c.read(favControllerProvider);
      expect(s.items, hasLength(1));
      expect(s.error, contains('late'));
      expect(s.isLoadingMore, isFalse);
      expect(s.currentPage, 1);
    });

    test('refresh reloads page 1', () async {
      when(() => get(page: 1)).thenAnswer((_) async => Right(page(['a'])));
      final c = build();
      await c.read(favControllerProvider.notifier).refresh();
      expect(c.read(favControllerProvider).items, hasLength(1));
    });

    testWidgets(
      'toggleFavourite when logged out shows dialog and returns false',
      (tester) async {
        final c = build(loggedIn: false);
        late BuildContext ctx;
        await tester.pumpL10n(
          Builder(
            builder: (context) {
              ctx = context;
              return const SizedBox();
            },
          ),
          overrides: [
            getFavouritesUsecaseProvider.overrideWithValue(get),
            addFavouriteUsecaseProvider.overrideWithValue(add),
            removeFavouriteUsecaseProvider.overrideWithValue(remove),
            authStateProvider.overrideWith(() => FakeAuthNotifier(false)),
          ],
        );
        final container = ProviderScope.containerOf(ctx);
        bool? result;
        result = await container
            .read(favControllerProvider.notifier)
            .toggleFavourite(ctx, 'L1', false);
        await tester.pump();
        expect(result, isFalse);
        expect(find.byType(AlertDialog), findsOneWidget);
        verifyNever(() => add.call(any()));
        expect(c, isNotNull);
      },
    );

    testWidgets('toggleFavourite add success: override set and list resynced', (
      tester,
    ) async {
      when(
        () => add.call('L1'),
      ).thenAnswer((_) async => Right(ToggleFavResponseModel(success: true)));
      when(() => get(page: 1)).thenAnswer((_) async => Right(page(['L1'])));
      late BuildContext ctx;
      await tester.pumpL10n(
        Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox();
          },
        ),
        overrides: [
          getFavouritesUsecaseProvider.overrideWithValue(get),
          addFavouriteUsecaseProvider.overrideWithValue(add),
          removeFavouriteUsecaseProvider.overrideWithValue(remove),
          authStateProvider.overrideWith(() => FakeAuthNotifier(true)),
        ],
      );
      final container = ProviderScope.containerOf(ctx);
      final ok = await container
          .read(favControllerProvider.notifier)
          .toggleFavourite(ctx, 'L1', false);
      await tester.pump();
      expect(ok, isTrue);
      final s = container.read(favControllerProvider);
      expect(s.isFavorite('L1', false), isTrue);
      expect(s.items.map((e) => e.id), ['L1']);
      verify(() => get(page: 1)).called(1);
    });

    testWidgets('toggleFavourite add failure reverts override', (tester) async {
      when(
        () => add.call(any()),
      ).thenAnswer((_) async => Left(Exception('no')));
      late BuildContext ctx;
      await tester.pumpL10n(
        Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox();
          },
        ),
        overrides: [
          getFavouritesUsecaseProvider.overrideWithValue(get),
          addFavouriteUsecaseProvider.overrideWithValue(add),
          removeFavouriteUsecaseProvider.overrideWithValue(remove),
          authStateProvider.overrideWith(() => FakeAuthNotifier(true)),
        ],
      );
      final container = ProviderScope.containerOf(ctx);
      final ok = await container
          .read(favControllerProvider.notifier)
          .toggleFavourite(ctx, 'L1', false);
      expect(ok, isFalse);
      expect(
        container.read(favControllerProvider).isFavorite('L1', true),
        isFalse,
      );
      verifyNever(() => get(page: any(named: 'page')));
    });

    testWidgets('toggleFavourite remove success drops item locally', (
      tester,
    ) async {
      when(
        () => remove.call('a'),
      ).thenAnswer((_) async => Right(ToggleFavResponseModel(success: true)));
      when(() => get(page: 1)).thenAnswer((_) async => Right(page(['a', 'b'])));
      late BuildContext ctx;
      await tester.pumpL10n(
        Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox();
          },
        ),
        overrides: [
          getFavouritesUsecaseProvider.overrideWithValue(get),
          addFavouriteUsecaseProvider.overrideWithValue(add),
          removeFavouriteUsecaseProvider.overrideWithValue(remove),
          authStateProvider.overrideWith(() => FakeAuthNotifier(true)),
        ],
      );
      final container = ProviderScope.containerOf(ctx);
      final n = container.read(favControllerProvider.notifier);
      await n.loadFavourites();
      final ok = await n.toggleFavourite(ctx, 'a', true);
      expect(ok, isTrue);
      final s = container.read(favControllerProvider);
      expect(s.items.map((e) => e.id), ['b']);
      expect(s.isFavorite('a', true), isFalse);
    });

    testWidgets('toggleFavourite remove failure restores item override only', (
      tester,
    ) async {
      when(
        () => remove.call(any()),
      ).thenAnswer((_) async => Left(Exception('no')));
      when(() => get(page: 1)).thenAnswer((_) async => Right(page(['a', 'b'])));
      late BuildContext ctx;
      await tester.pumpL10n(
        Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox();
          },
        ),
        overrides: [
          getFavouritesUsecaseProvider.overrideWithValue(get),
          addFavouriteUsecaseProvider.overrideWithValue(add),
          removeFavouriteUsecaseProvider.overrideWithValue(remove),
          authStateProvider.overrideWith(() => FakeAuthNotifier(true)),
        ],
      );
      final container = ProviderScope.containerOf(ctx);
      final n = container.read(favControllerProvider.notifier);
      await n.loadFavourites();
      final ok = await n.toggleFavourite(ctx, 'a', true);
      expect(ok, isFalse);
      final s = container.read(favControllerProvider);
      expect(s.isFavorite('a', false), isTrue);
      // Documented current behaviour: the optimistic local removal from the
      // fav list is not restored on failure (only the override is).
      expect(s.items.map((e) => e.id), ['b']);
    });

    test('logout resets state', () async {
      when(() => get(page: 1)).thenAnswer((_) async => Right(page(['a'])));
      final c = build();
      final n = c.read(favControllerProvider.notifier);
      await n.loadFavourites();
      expect(c.read(favControllerProvider).items, hasLength(1));
      c.read(authStateProvider.notifier).setLoggedOut();
      expect(c.read(favControllerProvider).items, isEmpty);
    });
  });
}
