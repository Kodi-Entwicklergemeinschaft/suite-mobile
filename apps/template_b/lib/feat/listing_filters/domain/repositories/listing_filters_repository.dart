import 'package:network/network.dart';
import '../../data/models/listing_page_filters_response_model.dart';

abstract class ListingFiltersRepository {
  Future<Either<Exception, ListingPageFiltersResponseModel>>
  getListingPageFilters({
    required String categorySlug,
    String? subcategorySlug,
  });
}
