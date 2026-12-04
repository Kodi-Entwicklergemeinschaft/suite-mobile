import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/fav/data/models/response/get_favourites_response_model.dart';
import 'package:template_b/feat/fav/data/models/response/toggle_fav_response_model.dart';
import 'package:template_b/feat/fav/data/repository/fav_repository_impl.dart';
import 'package:template_b/feat/fav/domain/repository/fav_repository.dart';

final addFavouriteUsecaseProvider = Provider<AddFavouriteUsecase>(
  (ref) => AddFavouriteUsecase(ref.watch(favRepositoryProvider)),
);

final removeFavouriteUsecaseProvider = Provider<RemoveFavouriteUsecase>(
  (ref) => RemoveFavouriteUsecase(ref.watch(favRepositoryProvider)),
);

final getFavouritesUsecaseProvider = Provider<GetFavouritesUsecase>(
  (ref) => GetFavouritesUsecase(ref.watch(favRepositoryProvider)),
);

class AddFavouriteUsecase {
  final FavRepository _repo;
  AddFavouriteUsecase(this._repo);
  Future<Either<Exception, ToggleFavResponseModel>> call(String id) =>
      _repo.addFavourite(id);
}

class RemoveFavouriteUsecase {
  final FavRepository _repo;
  RemoveFavouriteUsecase(this._repo);
  Future<Either<Exception, ToggleFavResponseModel>> call(String id) =>
      _repo.removeFavourite(id);
}

class GetFavouritesUsecase {
  final FavRepository _repo;
  GetFavouritesUsecase(this._repo);
  Future<Either<Exception, GetFavouritesResponseModel>> call({
    int page = 1,
    int limit = 20,
  }) => _repo.getFavourites(page: page, limit: limit);
}
