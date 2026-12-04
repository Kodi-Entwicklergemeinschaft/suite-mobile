import 'dart:developer' as dev;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/listing_page_filters_response_model.dart';
import '../domain/usecases/get_listing_page_filters_usecase.dart';
import 'listing_filter_selection_state.dart';

typedef ListingPageFiltersQuery = ({
  String categorySlug,
  String? subcategorySlug,
});

/// One-shot fetch of the filter groups configured for a listing category.
/// Folds errors to an empty list so callers only need to check "is there
/// anything to show", not thread error state through the UI.
final listingPageFiltersProviderFamily = FutureProvider.autoDispose
    .family<List<ListingFilterGroupModel>, ListingPageFiltersQuery>((
      ref,
      query,
    ) async {
      if (query.categorySlug.isEmpty) return const [];
      final useCase = ref.read(getListingPageFiltersUseCaseProvider);
      final result = await useCase(
        GetListingPageFiltersParams(
          categorySlug: query.categorySlug,
          subcategorySlug: query.subcategorySlug,
        ),
      );
      return result.fold((error) {
        dev.log(
          '[listingPageFiltersProviderFamily] Failed to fetch filters for '
          '${query.categorySlug}: $error',
          error: error,
        );
        return const [];
      }, (response) => response.filters);
    });

/// Current filter selection across all filter groups, keyed by a
/// caller-supplied identity (e.g. the consuming screen's family key) so
/// selections persist independently per screen instance.
///
/// `.autoDispose` so the selection resets once the consuming screen is
/// actually torn down (e.g. navigating back to a category grid and later
/// revisiting the same category should start unfiltered again). The
/// consuming screen must `ref.watch` this (not just `ref.read`) for the
/// duration of its own lifetime so the selection survives pushing/popping a
/// sub-screen (e.g. a listing detail) on top of it — see `listing_screen.dart`.
final listingFiltersSelectionProviderFamily = NotifierProvider.autoDispose
    .family<
      ListingFiltersSelectionNotifier,
      ListingFilterSelectionState,
      String
    >((key) => ListingFiltersSelectionNotifier());

class ListingFiltersSelectionNotifier
    extends Notifier<ListingFilterSelectionState> {
  @override
  ListingFilterSelectionState build() => const ListingFilterSelectionState();

  void setSelected(ListingFilterSelectionState selection) => state = selection;

  void clear() => state = const ListingFilterSelectionState();
}
