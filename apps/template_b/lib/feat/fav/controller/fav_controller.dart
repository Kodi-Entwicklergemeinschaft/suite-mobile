import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/bottom_navigation/presentation/auth_required_nav_screen.dart';
import 'package:template_b/feat/fav/data/models/response/toggle_fav_response_model.dart';
import 'package:template_b/feat/fav/domain/usecase/fav_usecase.dart';
import 'package:template_b/feat/fav/state/fav_state.dart';
import 'package:template_b/feat/listing/controllers/listing_detail_provider.dart';

final favControllerProvider = NotifierProvider<FavController, FavState>(
  () => FavController(),
);

class FavController extends Notifier<FavState> {
  @override
  FavState build() {
    // Favourite overrides/items belong to whoever is logged in — wipe them
    // on logout so a guest session never inherits another user's fav state.
    ref.listen<bool>(authStateProvider, (previous, next) {
      if (previous == true && next == false) {
        state = const FavState();
      }
    });
    return const FavState();
  }

  Future<void> loadFavourites() async {
    state = state.copyWith(isLoading: true);
    final usecase = ref.read(getFavouritesUsecaseProvider);
    final result = await usecase(page: 1);
    result.fold(
      (error) =>
          state = state.copyWith(isLoading: false, error: error.toString()),
      (data) => state = state.copyWith(
        isLoading: false,
        items: data.items ?? [],
        currentPage: 1,
        hasNextPage: data.hasNextPage,
      ),
    );
  }

  Future<void> loadMore() async {
    if (!state.hasNextPage || state.isLoadingMore) return;
    state = state.copyWith(isLoadingMore: true);
    final usecase = ref.read(getFavouritesUsecaseProvider);
    final result = await usecase(page: state.currentPage + 1);
    result.fold(
      (error) =>
          state = state.copyWith(isLoadingMore: false, error: error.toString()),
      (data) => state = state.copyWith(
        isLoadingMore: false,
        items: [...state.items, ...(data.items ?? [])],
        currentPage: state.currentPage + 1,
        hasNextPage: data.hasNextPage,
      ),
    );
  }

  Future<void> refresh() async => loadFavourites();

  /// Toggle favourite — checks auth, shows guest dialog if not logged in.
  /// Returns true if toggled successfully.
  Future<bool> toggleFavourite(
    BuildContext context,
    String listingId,
    bool currentIsFav,
  ) async {
    final isLoggedIn = ref.read(authStateProvider);
    if (!isLoggedIn) {
      showGuestSignInDialog(context);
      return false;
    }

    final newIsFav = !currentIsFav;

    // Optimistic update, shared by every widget watching this listing's id
    _setOverride(listingId, newIsFav);
    // Optimistic update on fav screen list
    _updateFavStateLocally(listingId, newIsFav);
    // Sync listing detail if open
    _syncListingDetail(listingId, newIsFav);

    final Either<Exception, ToggleFavResponseModel> result;
    if (newIsFav) {
      result = await ref.read(addFavouriteUsecaseProvider).call(listingId);
    } else {
      result = await ref.read(removeFavouriteUsecaseProvider).call(listingId);
    }
    result.fold(
      (error) {
        // Revert optimistic update on failure
        _setOverride(listingId, currentIsFav);
        _updateFavStateLocally(listingId, currentIsFav);
        _syncListingDetail(listingId, currentIsFav);
      },
      (_) {
        // Toggle sites pass differently-shaped models (ListingModel,
        // TemplateBActionItem, ...), so we can't synthesize a fav-list
        // entry locally — resync from the server so the fav screen
        // reflects newly-added favourites without waiting for a manual refresh.
        if (newIsFav) loadFavourites();
      },
    );
    return result.isRight();
  }

  void _setOverride(String listingId, bool isFav) {
    state = state.copyWith(overrides: {...state.overrides, listingId: isFav});
  }

  void _updateFavStateLocally(String listingId, bool isFav) {
    if (isFav) {
      // No-op here — the real list sync happens in loadFavourites()
      // once the add-favourite call succeeds.
    } else {
      // Remove from fav screen immediately
      state = state.copyWith(
        items: state.items.where((e) => e.id != listingId).toList(),
      );
    }
  }

  void _syncListingDetail(String listingId, bool isFav) {
    try {
      final detailState = ref.read(listingDetailProvider(listingId));
      if (detailState.listing?.id == listingId) {
        ref.read(listingDetailProvider(listingId).notifier).setFavourite(isFav);
      }
    } catch (_) {}
  }
}
