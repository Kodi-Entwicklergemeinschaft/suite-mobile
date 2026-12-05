import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/core/utils/config_mode.dart';
import '../models/listing_page_filters_response_model.dart';
import '../../domain/repositories/listing_filters_repository.dart';

class ListingFiltersRepositoryImpl implements ListingFiltersRepository {
  final ApiHelper _apiHelper;

  ListingFiltersRepositoryImpl(this._apiHelper);

  @override
  Future<Either<Exception, ListingPageFiltersResponseModel>>
  getListingPageFilters({
    required String categorySlug,
    String? subcategorySlug,
  }) async {
    if (!isLiveMode) {
      // Offline/demo mode: one filter set from the bundled config for every
      // category.
      try {
        final jsonStr = await rootBundle.loadString(
          'assets/config/listing_page_filters.json',
        );
        final data = json.decode(jsonStr) as Map<String, dynamic>;
        return Right(ListingPageFiltersResponseModel().fromJson(data));
      } catch (e) {
        return Left(Exception('Failed to load listing filters from asset: $e'));
      }
    }
    final params = <String, dynamic>{'category_slug': categorySlug};
    if (subcategorySlug != null && subcategorySlug.isNotEmpty) {
      params['subcategory_slug'] = subcategorySlug;
    }
    final result = await _apiHelper.getRequest<ListingPageFiltersResponseModel>(
      path: ApiEndpoints.listingPageFiltersConfig,
      params: params,
      create: () => ListingPageFiltersResponseModel(),
    );
    return result.fold((error) => Left(error), (response) => Right(response));
  }
}

final listingFiltersRepositoryProvider = Provider<ListingFiltersRepository>((
  ref,
) {
  return ListingFiltersRepositoryImpl(ref.watch(apiHelperProvider));
});
