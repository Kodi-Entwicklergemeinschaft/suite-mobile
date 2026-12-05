import 'package:network/network.dart';
import 'package:template_b/feat/fav/data/models/response/get_favourites_response_model.dart';
import 'package:template_b/feat/fav/data/models/response/toggle_fav_response_model.dart';

abstract class FavRepository {
  Future<Either<Exception, ToggleFavResponseModel>> addFavourite(
    String listingId,
  );
  Future<Either<Exception, ToggleFavResponseModel>> removeFavourite(
    String listingId,
  );
  Future<Either<Exception, GetFavouritesResponseModel>> getFavourites({
    int page,
    int limit,
  });
}
