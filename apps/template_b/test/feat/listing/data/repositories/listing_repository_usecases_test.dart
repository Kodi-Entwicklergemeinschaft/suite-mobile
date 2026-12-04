import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/data/models/listing_response_model.dart';
import 'package:template_b/feat/listing/data/models/vote_response_model.dart';
import 'package:template_b/feat/listing/data/repositories/listing_repository_impl.dart';
import 'package:template_b/feat/listing/domain/repositories/listing_repository.dart';
import 'package:template_b/feat/listing/domain/usecases/cast_vote_usecase.dart';
import 'package:template_b/feat/listing/domain/usecases/get_listing_detail_usecase.dart';
import 'package:template_b/feat/listing/domain/usecases/get_listings_usecase.dart';
import 'package:template_b/feat/listing/domain/usecases/retract_vote_usecase.dart';

import '../../../../helpers/home_listing_api.dart';
import '../../../../helpers/mocks.dart';

class MockListingRepository extends Mock implements ListingRepository {}

void main() {
  group('ListingRepositoryImpl', () {
    late MockApiHelper api;
    late ListingRepositoryImpl repo;

    setUp(() {
      api = MockApiHelper();
      repo = ListingRepositoryImpl(api);
    });

    test('getListings sends path + filter query params', () async {
      stubGet<ListingResponseModel>(api, Right(ListingResponseModel()));
      final r = await repo.getListings(
        ListingFilterModel(search: 'abc', page: 2, limit: 5),
      );
      expect(r.isRight(), isTrue);
      final c = captureGet<ListingResponseModel>(api);
      expect(c.path, '/api/listings');
      expect(c.params, {'search': 'abc', 'page': 2, 'limit': 5});
    });

    test('getListings propagates Left', () async {
      final e = Exception('x');
      stubGet<ListingResponseModel>(api, Left(e));
      expect(
        await repo.getListings(ListingFilterModel()),
        Left<Exception, ListingResponseModel>(e),
      );
    });

    test('getListingById / getListingBySlug paths', () async {
      stubGet<ListingModel>(api, Right(ListingModel(id: '1')));
      await repo.getListingById('abc');
      expect(captureGet<ListingModel>(api).path, '/api/listings/abc');
      clearInteractions(api);
      await repo.getListingBySlug('my-slug');
      expect(captureGet<ListingModel>(api).path, '/api/listings/slug/my-slug');
    });

    test('castVote posts optionId to vote path', () async {
      stubPost<VoteResponseModel>(api, Right(VoteResponseModel()));
      await repo.castVote('L1', 'O1');
      final c = verify(
        () => api.postRequest<VoteResponseModel>(
          path: captureAny(named: 'path'),
          create: any(named: 'create'),
          cancelToken: any(named: 'cancelToken'),
          body: captureAny(named: 'body'),
          bodyList: any(named: 'bodyList'),
          headers: any(named: 'headers'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).captured;
      expect(c[0], '/api/listings/L1/vote');
      expect(c[1], {'optionId': 'O1'});
    });

    test('retractVote deletes vote path', () async {
      when(
        () => api.deleteRequest<VoteResponseModel>(
          path: any(named: 'path'),
          create: any(named: 'create'),
          cancelToken: any(named: 'cancelToken'),
          body: any(named: 'body'),
          headers: any(named: 'headers'),
          queryParameters: any(named: 'queryParameters'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).thenAnswer((_) async => Right(VoteResponseModel()));
      final r = await repo.retractVote('L1');
      expect(r.isRight(), isTrue);
      verify(
        () => api.deleteRequest<VoteResponseModel>(
          path: '/api/listings/L1/vote',
          create: any(named: 'create'),
          cancelToken: any(named: 'cancelToken'),
          body: any(named: 'body'),
          headers: any(named: 'headers'),
          queryParameters: any(named: 'queryParameters'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).called(1);
    });
  });

  group('use cases', () {
    late MockListingRepository repo;
    setUp(() => repo = MockListingRepository());

    test('GetListingDetailUseCase picks id vs slug', () async {
      when(
        () => repo.getListingById(any()),
      ).thenAnswer((_) async => Right(ListingModel(id: 'a')));
      when(
        () => repo.getListingBySlug(any()),
      ).thenAnswer((_) async => Right(ListingModel(id: 'b')));
      final uc = GetListingDetailUseCase(repository: repo);
      await uc(GetListingDetailParams(listingId: 'x'));
      verify(() => repo.getListingById('x')).called(1);
      verifyNever(() => repo.getListingBySlug(any()));
      await uc(GetListingDetailParams(listingId: 'y', bySlug: true));
      verify(() => repo.getListingBySlug('y')).called(1);
      await uc(GetListingDetailParams(listingId: 'z', bySlug: null));
      verify(() => repo.getListingById('z')).called(1);
    });

    test('GetListingsUseCase delegates and propagates error', () async {
      final f = ListingFilterModel();
      final e = Exception('e');
      when(() => repo.getListings(f)).thenAnswer((_) async => Left(e));
      final r = await GetListingsUseCase(repository: repo)(f);
      expect(r, Left<Exception, ListingResponseModel>(e));
    });

    test('CastVote / RetractVote delegate', () async {
      when(
        () => repo.castVote(any(), any()),
      ).thenAnswer((_) async => Right(VoteResponseModel()));
      when(
        () => repo.retractVote(any()),
      ).thenAnswer((_) async => Right(VoteResponseModel()));
      await CastVoteUseCase(repository: repo)(
        CastVoteParams(listingId: 'l', optionId: 'o'),
      );
      verify(() => repo.castVote('l', 'o')).called(1);
      await RetractVoteUseCase(repository: repo)('l');
      verify(() => repo.retractVote('l')).called(1);
    });

    test('NoParams usable', () {
      expect(const NoParams(), isA<NoParams>());
    });
  });
}
