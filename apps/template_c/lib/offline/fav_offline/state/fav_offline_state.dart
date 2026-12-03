import 'package:template_c/core/constant/state_constant.dart';
import 'package:template_c/feat/fav/data/model/response_model/get_fav_categories_response_model.dart';
import 'package:template_c/feat/listing/data/models/listing_model.dart';

class FavOfflineState {
  List<ListingModel> listingModelList;
  List<String> unselectedFavList;
  StateConstant stateConstant;
  // Dropdown categories cached from /favorites/categories while online.
  List<FavCategoryItemModel> categories;
  // Slug of the selected top-level category; empty means no filter.
  String selectedCategory;
  FavOfflineState(
    this.listingModelList,
    this.unselectedFavList,
    this.stateConstant, {
    this.categories = const [],
    this.selectedCategory = '',
  });

  FavOfflineState copyWith({
    List<ListingModel>? listingModelList,
    List<String>? unselectedFavList,
    StateConstant? stateConstant,
    List<FavCategoryItemModel>? categories,
    String? selectedCategory,
  }) {
    return FavOfflineState(
      listingModelList ?? this.listingModelList,
      unselectedFavList ?? this.unselectedFavList,
      stateConstant ?? this.stateConstant,
      categories: categories ?? this.categories,
      selectedCategory: selectedCategory ?? this.selectedCategory,
    );
  }

  /// Favourites belonging to [selectedCategory] (or one of its children).
  List<ListingModel> get filteredList {
    if (selectedCategory.isEmpty) return listingModelList;
    final category = categories
        .where((c) => c.slug == selectedCategory)
        .firstOrNull;
    final slugs = {
      selectedCategory,
      ...?category?.children.map((c) => c.slug).whereType<String>(),
    };
    return listingModelList
        .where(
          (e) =>
              slugs.contains(e.categorySlug) ||
              slugs.contains(e.subcategorySlug),
        )
        .toList();
  }
}
