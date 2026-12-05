import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/feat/fav/data/models/response/get_favourites_response_model.dart';
import 'package:template_b/feat/fav/data/models/response/toggle_fav_response_model.dart';
import 'package:template_b/core/utils/config_mode.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:template_b/core/utils/offline_demo_store.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/data/models/listing_response_model.dart';

final favServiceProvider = Provider<FavService>(
  (ref) => FavService(apiHelper: ref.watch(apiHelperProvider)),
);

class FavService {
  final ApiHelper apiHelper;

  FavService({required this.apiHelper});

  Future<Either<Exception, ToggleFavResponseModel>> addFavourite(
    String listingId,
  ) async {
    if (!isLiveMode) {
      OfflineDemoStore.favouriteListingIds.add(listingId);
      return Right(ToggleFavResponseModel(success: true));
    }
    final result = await apiHelper.postRequest<ToggleFavResponseModel>(
      path:
          '${ApiEndpoints.favouriteBase}/$listingId${ApiEndpoints.favouriteSuffix}',
      create: () => ToggleFavResponseModel(),
    );
    return result.fold((l) => Left(l), (r) => Right(r));
  }

  Future<Either<Exception, ToggleFavResponseModel>> removeFavourite(
    String listingId,
  ) async {
    if (!isLiveMode) {
      OfflineDemoStore.favouriteListingIds.remove(listingId);
      return Right(ToggleFavResponseModel(success: true));
    }
    final result = await apiHelper.deleteRequest<ToggleFavResponseModel>(
      path:
          '${ApiEndpoints.favouriteBase}/$listingId${ApiEndpoints.favouriteSuffix}',
      create: () => ToggleFavResponseModel(),
    );
    return result.fold((l) => Left(l), (r) => Right(r));
  }

  Future<Either<Exception, GetFavouritesResponseModel>> getFavourites({
    int page = 1,
    int limit = 20,
  }) async {
    if (!isLiveMode) return _getFavouritesOffline(page);
    final result = await apiHelper.getRequest<GetFavouritesResponseModel>(
      path: ApiEndpoints.getFavourites,
      params: {'page': page.toString(), 'limit': limit.toString()},
      create: () => GetFavouritesResponseModel(),
    );
    return result.fold((l) => Left(l), (r) => Right(r));
  }

  /// Offline/demo mode: the bundled listings the user marked as favourite
  /// this session, as a single page.
  Future<Either<Exception, GetFavouritesResponseModel>> _getFavouritesOffline(
    int page,
  ) async {
    try {
      final items = <ListingModel>[];
      if (page == 1) {
        final jsonStr = await rootBundle.loadString('assets/config/news.json');
        final data = json.decode(jsonStr) as Map<String, dynamic>;
        final listings = ListingResponseModel().fromJson(data).items ?? [];
        items.addAll(
          listings
              .where(
                (l) =>
                    l.id != null &&
                    OfflineDemoStore.favouriteListingIds.contains(l.id),
              )
              .map((l) => l.copyWith(isFavorite: true)),
        );
      }
      return Right(
        GetFavouritesResponseModel(
          success: true,
          items: items,
          meta: GetFavouritesMeta(
            page: page,
            limit: items.length,
            total: items.length,
            totalPages: 1,
            hasNextPage: false,
            hasPreviousPage: page > 1,
          ),
        ),
      );
    } catch (e) {
      return Left(Exception('Failed to load favourites from asset: $e'));
    }
  }
}
