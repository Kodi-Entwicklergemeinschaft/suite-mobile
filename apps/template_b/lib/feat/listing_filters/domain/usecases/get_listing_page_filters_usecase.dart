import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import '../../data/models/listing_page_filters_response_model.dart';
import '../../data/repositories/listing_filters_repository_impl.dart';
import '../repositories/listing_filters_repository.dart';

class GetListingPageFiltersParams {
  final String categorySlug;
  final String? subcategorySlug;

  const GetListingPageFiltersParams({
    required this.categorySlug,
    this.subcategorySlug,
  });
}

class GetListingPageFiltersUseCase
    implements
        BaseUseCase<
          ListingPageFiltersResponseModel,
          GetListingPageFiltersParams
        > {
  final ListingFiltersRepository repository;

  GetListingPageFiltersUseCase({required this.repository});

  @override
  Future<Either<Exception, ListingPageFiltersResponseModel>> call(
    GetListingPageFiltersParams params,
  ) {
    return repository.getListingPageFilters(
      categorySlug: params.categorySlug,
      subcategorySlug: params.subcategorySlug,
    );
  }
}

final getListingPageFiltersUseCaseProvider = Provider((ref) {
  return GetListingPageFiltersUseCase(
    repository: ref.watch(listingFiltersRepositoryProvider),
  );
});
