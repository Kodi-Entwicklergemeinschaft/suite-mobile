import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The latest favourite state per listing id, shared by the app and its
/// feature packages, so a heart toggled on one screen shows on every other
/// straight away. An entry wins over the `isFavorite` a listing API returned.
/// Invalidate it when the user changes (logout, account deletion, session
/// expiry).
final favoriteOverridesProvider =
    NotifierProvider<FavoriteOverridesNotifier, Map<String, bool>>(
  FavoriteOverridesNotifier.new,
);

class FavoriteOverridesNotifier extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() => const {};

  void set(String listingId, bool isFavorite) {
    if (state[listingId] == isFavorite) return;
    state = {...state, listingId: isFavorite};
  }
}

extension FavoriteOverrides on Map<String, bool> {
  /// The shared state of [listingId], else [fallback] (the API's value).
  bool isFavorite(String listingId, bool fallback) =>
      this[listingId] ?? fallback;
}
