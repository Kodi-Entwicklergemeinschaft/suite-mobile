import 'dart:developer';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_c/core/constant/state_constant.dart';
import 'package:template_c/feat/fav/controller/favourite_toggle_service.dart';
import 'package:template_c/core/utils/listing_utils.dart';
import 'package:template_c/feat/home/state/expandable_section_state.dart';
import 'package:template_c/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_c/feat/listing/domain/usecases/get_listings_usecase.dart';

/// Backs a home-screen split section (interest-matched / "more events")
/// that expands in place with pagination on "See All" — unlike
/// [ListingScreenController], which pushes a separate, always-expanded
/// screen shared by bottom-nav tabs and category browsing.
///
/// Family key format: "interest_{dayKey}" or "others_{dayKey}", see
/// [ListingFamilyKey.interestSection] / [ListingFamilyKey.othersSection].
final expandableSectionControllerProvider = NotifierProvider.autoDispose
    .family<ExpandableSectionController, ExpandableSectionState, String>(
      (familyKey) => ExpandableSectionController(familyKey),
    );

class ExpandableSectionController extends Notifier<ExpandableSectionState> {
  final String familyKey;

  ExpandableSectionController(this.familyKey);

  GetListingsUseCase get _useCase => ref.read(getListingUseCaseProvider);

  @override
  ExpandableSectionState build() {
    return const ExpandableSectionState(stateConstant: StateConstant.loading);
  }

  /// Initial preview fetch — called with the section's base filter
  /// (interest-matched or "others", date-scoped).
  Future<void> getListing(ListingFilterModel filter) async {
    await _fetchPage(1, filter, replace: true);
  }

  /// "See All" — expands the section and loads the first page beyond the
  /// initial preview.
  Future<void> expand() async {
    if (state.isExpanded) return;
    state = state.copyWith(isExpanded: true);
    await loadMore();
  }

  /// Load the next page. No-ops when already loading or no more pages.
  Future<void> loadMore() async {
    final filter = state.filter;
    if (filter == null) return;
    if (state.isLoadingMore || state.isRefreshing) return;
    if (!state.hasMore) return;
    if (state.stateConstant == StateConstant.loading) return;
    await _fetchPage(state.currentPage + 1, filter, replace: false);
  }

  /// Pull-to-refresh — resets to page 1 and collapses back to the preview.
  Future<void> refresh() async {
    final filter = state.filter;
    if (filter == null || state.isRefreshing) return;
    state = state.copyWith(
      isRefreshing: true,
      hasMore: true,
      isExpanded: false,
    );
    await _fetchPage(1, filter, replace: true);
  }

  Future<void> addFav({required String id}) async {
    await ref
        .read(favouriteToggleServiceProvider)
        .toggleFav(id: id, newValue: true);
  }

  Future<void> removeFav({required String id}) async {
    await ref
        .read(favouriteToggleServiceProvider)
        .toggleFav(id: id, newValue: false);
  }

  /// Called by [FavouriteToggleService] to update this section's list locally.
  void updateFavStatus(String id, bool isFav) {
    final index = state.items.indexWhere((item) => item.id == id);
    if (index == -1) return;
    final updated = [...state.items];
    updated[index] = updated[index].copyWith(isFavorite: isFav);
    state = state.copyWith(items: updated);
  }

  Future<void> _fetchPage(
    int page,
    ListingFilterModel baseFilter, {
    required bool replace,
  }) async {
    final baseWithPage = baseFilter.copyWith(page: page);

    final pref = ref.read(preferenceManagerProvider);
    final filter = injectDeviceValues(baseWithPage, pref);

    log(
      'familyKey : $familyKey\nqueryPath : ${filter.toDebugUri()}',
      name: 'ExpandableSectionController',
    );

    if (replace) {
      state = state.copyWith(
        stateConstant: StateConstant.loading,
        filter: baseWithPage,
        items: [],
        currentPage: 0,
      );
    } else {
      state = state.copyWith(isLoadingMore: true, filter: baseWithPage);
    }

    try {
      final result = await _useCase.call(filter);

      if (!ref.mounted) return;

      result.fold(
        (error) {
          log(
            'error [$familyKey] p$page: $error',
            name: 'ExpandableSectionController',
          );
          state = state.copyWith(
            stateConstant: StateConstant.error,
            message: error.toString(),
            isRefreshing: false,
            isLoadingMore: false,
          );
        },
        (response) {
          final newItems = response.items ?? [];
          final merged = replace ? newItems : [...state.items, ...newItems];
          final hasMore = response.meta?.hasNextPage ?? newItems.isNotEmpty;

          log(
            'success [$familyKey] p$page: ${newItems.length} items, hasMore=$hasMore',
            name: 'ExpandableSectionController',
          );

          state = state.copyWith(
            stateConstant: StateConstant.success,
            items: merged,
            currentPage: page,
            hasMore: hasMore,
            isRefreshing: false,
            isLoadingMore: false,
          );
        },
      );
    } catch (e) {
      log(
        'exception [$familyKey] p$page: $e',
        name: 'ExpandableSectionController',
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        stateConstant: StateConstant.error,
        message: e.toString(),
        isRefreshing: false,
        isLoadingMore: false,
      );
    }
  }
}
