import 'dart:convert';

import 'package:common_components/common_components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/core/utils/config_mode.dart';
import 'package:template_b/core/utils/offline_demo_store.dart';
import '../models/listing_filter_model.dart';
import '../models/listing_model.dart';
import '../models/listing_response_model.dart';
import '../models/vote_response_model.dart';
import '../../domain/repositories/listing_repository.dart';

/// Implementation of ListingRepository using API calls.
///
/// In offline/demo mode (see [isLiveMode]) listings come from the bundled
/// `assets/config/news.json` / `news_detail.json`, and favourites and poll
/// votes are kept in [OfflineDemoStore] for the session.
class ListingRepositoryImpl implements ListingRepository {
  final ApiHelper _apiHelper;

  ListingRepositoryImpl(this._apiHelper);

  @override
  Future<Either<Exception, ListingResponseModel>> getListings(
    ListingFilterModel filter,
  ) async {
    if (!isLiveMode) return _getListingsFromAsset(filter);
    final result = await _apiHelper.getRequest<ListingResponseModel>(
      path: '/api/listings',
      params: filter.toQueryParams(),
      create: () => ListingResponseModel(),
    );
    return result.fold((error) => Left(error), (response) => Right(response));
  }

  @override
  Future<Either<Exception, ListingModel>> getListingById(
    String listingId,
  ) async {
    if (!isLiveMode) {
      return _getListingDetailFromAsset((l) => l.id == listingId);
    }
    final result = await _apiHelper.getRequest<ListingModel>(
      path: '/api/listings/$listingId',
      create: () => ListingModel(),
    );
    return result.fold((error) => Left(error), (listing) => Right(listing));
  }

  @override
  Future<Either<Exception, ListingModel>> getListingBySlug(String slug) async {
    if (!isLiveMode) {
      return _getListingDetailFromAsset((l) => l.slug == slug);
    }
    final result = await _apiHelper.getRequest<ListingModel>(
      path: '/api/listings/slug/$slug',
      create: () => ListingModel(),
    );
    return result.fold((error) => Left(error), (listing) => Right(listing));
  }

  @override
  Future<Either<Exception, VoteResponseModel>> castVote(
    String listingId,
    String optionId,
  ) async {
    if (!isLiveMode) {
      OfflineDemoStore.pollVotes[listingId] = optionId;
      return Right(VoteResponseModel());
    }
    final result = await _apiHelper.postRequest<VoteResponseModel>(
      path:
          '${ApiEndpoints.apiBase}/listings/$listingId${ApiEndpoints.pollVoteSuffix}',
      body: {'optionId': optionId},
      create: () => VoteResponseModel(),
    );
    return result.fold((error) => Left(error), (response) => Right(response));
  }

  @override
  Future<Either<Exception, VoteResponseModel>> retractVote(
    String listingId,
  ) async {
    if (!isLiveMode) {
      OfflineDemoStore.pollVotes.remove(listingId);
      return Right(VoteResponseModel());
    }
    final result = await _apiHelper.deleteRequest<VoteResponseModel>(
      path:
          '${ApiEndpoints.apiBase}/listings/$listingId${ApiEndpoints.pollVoteSuffix}',
      create: () => VoteResponseModel(),
    );
    return result.fold((error) => Left(error), (response) => Right(response));
  }

  // ---------------------------------------------------------------------------
  // Offline/demo mode
  // ---------------------------------------------------------------------------

  Future<List<ListingModel>> _loadAssetListings() async {
    final jsonStr = await rootBundle.loadString('assets/config/news.json');
    final data = json.decode(jsonStr) as Map<String, dynamic>;
    final items = ListingResponseModel().fromJson(data).items ?? const [];
    return items.map(_applyDemoState).toList();
  }

  /// Applies the session's favourites and poll votes to a bundled listing.
  ListingModel _applyDemoState(ListingModel listing) {
    final id = listing.id;
    final vote = id == null ? null : OfflineDemoStore.pollVotes[id];
    return listing.copyWith(
      isFavorite:
          id != null && OfflineDemoStore.favouriteListingIds.contains(id),
      pollOptions: listing.pollOptions
          ?.map(
            (option) => PollOptionModel(
              id: option.id,
              title: option.title,
              voteCount:
                  (option.voteCount ?? 0) +
                  (vote != null && vote == option.id ? 1 : 0),
              votedByMe: vote != null && vote == option.id,
            ),
          )
          .toList(),
    );
  }

  Future<Either<Exception, ListingResponseModel>> _getListingsFromAsset(
    ListingFilterModel filter,
  ) async {
    try {
      // The bundled file is a single page of demo data.
      if ((filter.page ?? 1) > 1) {
        return Right(
          ListingResponseModel(
            success: true,
            items: const [],
            meta: ListingMetaModel(
              page: filter.page,
              hasNextPage: false,
              hasPreviousPage: true,
            ),
          ),
        );
      }

      final query = filter.search?.trim().toLowerCase() ?? '';
      final favouritesOnly =
          filter.extraQueryParams?['favoritesOnly']?.toLowerCase() == 'true';

      final items = (await _loadAssetListings()).where((listing) {
        if (filter.createdByUserId != null &&
            listing.createdByUserId != filter.createdByUserId) {
          return false;
        }
        if (favouritesOnly && listing.isFavorite != true) return false;
        if (query.isNotEmpty) {
          final text = '${listing.title ?? ''} ${listing.summary ?? ''}'
              .toLowerCase();
          if (!text.contains(query)) return false;
        }
        return true;
      }).toList();

      return Right(
        ListingResponseModel(
          success: true,
          items: items,
          meta: ListingMetaModel(
            page: 1,
            limit: items.length,
            total: items.length,
            totalPages: 1,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        ),
      );
    } catch (e) {
      return Left(Exception('Failed to load listings from asset: $e'));
    }
  }

  /// Looks the listing up in `news.json` first, then falls back to the
  /// sample detail in `news_detail.json`.
  Future<Either<Exception, ListingModel>> _getListingDetailFromAsset(
    bool Function(ListingModel listing) matches,
  ) async {
    try {
      for (final listing in await _loadAssetListings()) {
        if (matches(listing)) return Right(listing);
      }
      final jsonStr = await rootBundle.loadString(
        'assets/config/news_detail.json',
      );
      final data = json.decode(jsonStr) as Map<String, dynamic>;
      return Right(_applyDemoState(ListingModel().fromJson(data)));
    } catch (e) {
      return Left(Exception('Failed to load listing detail from asset: $e'));
    }
  }
}

/// Provider for ListingRepository
final listingRepositoryProvider = Provider<ListingRepository>((ref) {
  final apiHelper = ref.watch(apiHelperProvider);
  return ListingRepositoryImpl(apiHelper);
});
