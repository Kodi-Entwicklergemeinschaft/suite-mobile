import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/fav/data/models/response/get_favourites_response_model.dart';
import 'package:template_b/feat/fav/data/models/response/toggle_fav_response_model.dart';
import 'package:template_b/feat/fav/data/service/fav_service.dart';
import 'package:template_b/feat/fav/domain/repository/fav_repository.dart';

final favRepositoryProvider = Provider<FavRepository>(
  (ref) => FavRepositoryImpl(ref.watch(favServiceProvider)),
);

class FavRepositoryImpl implements FavRepository {
  final FavService _service;

  FavRepositoryImpl(this._service);

  @override
  Future<Either<Exception, ToggleFavResponseModel>> addFavourite(
    String listingId,
  ) => _service.addFavourite(listingId);

  @override
  Future<Either<Exception, ToggleFavResponseModel>> removeFavourite(
    String listingId,
  ) => _service.removeFavourite(listingId);

  @override
  Future<Either<Exception, GetFavouritesResponseModel>> getFavourites({
    int page = 1,
    int limit = 20,
  }) => _service.getFavourites(page: page, limit: limit);
}
