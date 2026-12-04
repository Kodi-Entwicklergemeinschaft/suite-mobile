import 'package:template_b/feat/listing/data/models/listing_model.dart';

class FavState {
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final List<ListingModel> items;
  final int currentPage;
  final bool hasNextPage;
  final Map<String, bool> overrides;

  const FavState({
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.items = const [],
    this.currentPage = 1,
    this.hasNextPage = false,
    this.overrides = const {},
  });

  FavState copyWith({
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    List<ListingModel>? items,
    int? currentPage,
    bool? hasNextPage,
    Map<String, bool>? overrides,
  }) {
    return FavState(
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
      items: items ?? this.items,
      currentPage: currentPage ?? this.currentPage,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      overrides: overrides ?? this.overrides,
    );
  }

  bool isFavorite(String listingId, bool fallback) =>
      overrides[listingId] ?? fallback;
}
