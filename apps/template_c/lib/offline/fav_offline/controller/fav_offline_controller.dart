import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_c/core/constant/state_constant.dart';
import 'package:template_c/feat/fav/data/model/request_model/get_fav_request_model.dart';
import 'package:template_c/feat/fav/data/model/response_model/get_fav_categories_response_model.dart';
import 'package:template_c/feat/fav/domain/usecase/get_fav_use_case.dart';
import 'package:template_c/feat/listing/data/models/listing_model.dart';
import 'package:template_c/offline/core/box_constant.dart';
import 'package:template_c/offline/fav_offline/state/fav_offline_state.dart';
import 'package:preference_manager/hive_service.dart';

final favOfflineControllerProvider =
    NotifierProvider<FavOfflineController, FavOfflineState>(
      () => FavOfflineController(),
    );

class FavOfflineController extends Notifier<FavOfflineState> {
  static String get _boxName => BoxKey.templateC.name;
  static String get _favKey => BoxItemKeyConstant.favKey.name;
  static String get _unselectedFavKey =>
      BoxItemKeyConstant.unselectedFavKey.name;
  static String get _categoriesKey => BoxItemKeyConstant.favCategoriesKey.name;

  @override
  FavOfflineState build() {
    return FavOfflineState([], [], StateConstant.loading);
  }

  Future<List<ListingModel>> _readList() async {
    final raw = await HiveService.instance.get<dynamic>(_boxName, _favKey);
    if (raw == null) return [];
    return (raw as List)
        .map((e) => ListingModel().fromJson(_deepCastMap(e as Map)))
        .toList();
  }

  Map<String, dynamic> _deepCastMap(Map map) {
    return map.map((key, value) {
      final castValue = switch (value) {
        Map() => _deepCastMap(value),
        List() => _deepCastList(value),
        _ => value,
      };
      return MapEntry(key.toString(), castValue);
    });
  }

  dynamic _deepCastList(List list) {
    return list.map((e) {
      if (e is Map) return _deepCastMap(e);
      if (e is List) return _deepCastList(e);
      return e;
    }).toList();
  }

  Future<void> _writeList(List<ListingModel> items) async {
    await HiveService.instance.put<dynamic>(
      _boxName,
      _favKey,
      items.map((e) => e.toJson()).toList(),
    );
  }

  Future<List<String>> _readUnselectedList() async {
    final raw = await HiveService.instance.get<dynamic>(
      _boxName,
      _unselectedFavKey,
    );
    if (raw == null) return [];
    return (raw as List).cast<String>();
  }

  Future<void> _writeUnselectedList(List<String> ids) async {
    await HiveService.instance.put<dynamic>(_boxName, _unselectedFavKey, ids);
  }

  Future<List<FavCategoryItemModel>> _readCategories() async {
    final raw = await HiveService.instance.get<dynamic>(
      _boxName,
      _categoriesKey,
    );
    if (raw == null) return [];
    return (raw as List)
        .map((e) => FavCategoryItemModel.fromJson(_deepCastMap(e as Map)))
        .toList();
  }

  /// Caches the fav dropdown categories so the offline screen can show the
  /// same category switcher as the online one.
  Future<void> saveCategories(List<FavCategoryItemModel> categories) async {
    try {
      await HiveService.instance.put<dynamic>(
        _boxName,
        _categoriesKey,
        categories.map((e) => e.toJson()).toList(),
      );
    } catch (e) {
      debugPrint('FavOffline: saveCategories error → $e');
    }
  }

  Future<void>? _syncInFlight;
  bool _syncAgain = false;

  /// Replaces the offline cache with the server's favourites — the same
  /// categories and lists the online fav screen shows (Organizer excluded).
  ///
  /// Called at app start and after every successful fav add/remove, so a
  /// favourite added from any screen is available offline straight away.
  /// Overlapping calls are coalesced into one follow-up run.
  Future<void> syncFromServer() async {
    if (_syncInFlight != null) {
      _syncAgain = true;
      return _syncInFlight;
    }
    _syncInFlight = () async {
      do {
        _syncAgain = false;
        await _syncFromServerOnce();
      } while (_syncAgain);
    }();
    try {
      await _syncInFlight;
    } finally {
      _syncInFlight = null;
    }
  }

  Future<void> _syncFromServerOnce() async {
    try {
      final useCase = ref.read(getFavUseCaseProvider);
      final categoriesResult = await useCase.getFavCategories();
      // Bail out on failure so a network error never wipes the cache.
      final categories = categoriesResult.fold(
        (l) {
          debugPrint('FavOffline: sync categories error → $l');
          return null;
        },
        (r) => (r.data ?? [])
            .where((c) => c.enabled && c.slug?.isNotEmpty == true)
            .toList(),
      );
      if (categories == null) return;

      final requests = categories.isEmpty
          ? [(GetFavRequestModel(limit: 30), null)]
          : categories.map(
              (c) => (
                GetFavRequestModel(limit: 30, subcategorySlug: c.slug),
                c.slug,
              ),
            );

      final items = <String, ListingModel>{};
      for (final (request, categorySlug) in requests) {
        final result = await useCase.call(request);
        final page = result.fold((l) {
          debugPrint('FavOffline: sync listing error → $l');
          return null;
        }, (r) => r.items ?? <ListingModel>[]);
        if (page == null) return;
        for (final item in page) {
          if (item.id == null) continue;
          // Offline filtering matches on categorySlug, so make sure it is set.
          items[item.id!] = item.categorySlug == null && categorySlug != null
              ? item.copyWith(categorySlug: categorySlug)
              : item;
        }
      }

      await saveCategories(categories);
      await _writeList(items.values.toList());
      debugPrint('FavOffline: synced ${items.length} favourites');
    } catch (e) {
      debugPrint('FavOffline: syncFromServer error → $e');
    }
  }

  /// Categories that still have at least one offline favourite.
  ///
  /// The cached list is only refreshed at app start, so a category whose
  /// first favourite was added later (e.g. hearting a construction site) is
  /// missing from it. Such categories are derived from the items themselves
  /// and appended, so their favourites never end up unreachable offline.
  List<FavCategoryItemModel> _nonEmptyCategories(
    List<FavCategoryItemModel> categories,
    List<ListingModel> items,
  ) {
    Set<String> slugsOf(FavCategoryItemModel cat) => {
      cat.slug,
      ...cat.children.map((c) => c.slug),
    }.whereType<String>().toSet();

    final visible = categories.where((cat) {
      final slugs = slugsOf(cat);
      return items.any(
        (e) =>
            slugs.contains(e.categorySlug) || slugs.contains(e.subcategorySlug),
      );
    }).toList();

    final known = categories.expand(slugsOf).toSet();
    for (final item in items) {
      final slug = item.categorySlug;
      if (slug == null || slug.isEmpty || known.contains(slug)) continue;
      if (known.contains(item.subcategorySlug)) continue;
      known.add(slug);
      visible.add(
        FavCategoryItemModel(slug: slug, title: item.categoryTitle ?? slug),
      );
    }
    return visible;
  }

  /// Keeps [current] if it is still a visible category, otherwise falls back
  /// to the first one (empty when there are none, which disables filtering).
  String _resolveSelected(
    String current,
    List<FavCategoryItemModel> categories,
  ) {
    if (categories.any((c) => c.slug == current)) return current;
    return categories.firstOrNull?.slug ?? '';
  }

  void updateSelectedCategory(String slug) {
    state = state.copyWith(selectedCategory: slug);
  }

  Future<void> addFavItem(ListingModel item) async {
    try {
      final items = await _readList();
      final exists = items.any((e) => e.id == item.id);
      if (!exists) {
        items.add(item);
        await _writeList(items);
        debugPrint('FavOffline: added → ${item.id}');
      }
    } catch (e) {
      debugPrint('FavOffline: addFavItem error → $e');
    }
  }

  Future<void> removeFavItem(String id) async {
    try {
      final items = await _readList();
      items.removeWhere((e) => e.id == id);
      await _writeList(items);
      final unselected = [...state.unselectedFavList, id];
      await _writeUnselectedList(unselected);
      final categories = _nonEmptyCategories(await _readCategories(), items);
      state = state.copyWith(
        unselectedFavList: unselected,
        listingModelList: items,
        categories: categories,
        selectedCategory: _resolveSelected(state.selectedCategory, categories),
      );
      debugPrint('FavOffline: removed → $id');
    } catch (e) {
      debugPrint('FavOffline: removeFavItem error → $e');
    }
  }

  /// Returns all IDs that were unfavourited while offline.
  /// Reads from Hive to guarantee freshness even if state was not yet loaded.
  Future<List<String>> getUnselectedFavIds() async {
    try {
      return await _readUnselectedList();
    } catch (e) {
      debugPrint('FavOffline: getUnselectedFavIds error → $e');
      return [];
    }
  }

  /// Returns true if a listing with [id] is saved in the fav box.
  Future<bool> isFavorite(String id) async {
    try {
      final items = await _readList();
      return items.any((e) => e.id == id);
    } catch (e) {
      debugPrint('FavOffline: isFavorite error → $e');
      return false;
    }
  }

  Future<int> get favCount async {
    final items = await _readList();
    return items.length;
  }

  Future<void> clearAllFavItems() async {
    try {
      await _writeList([]);
      debugPrint('FavOffline: all fav items cleared');
    } catch (e) {
      debugPrint('FavOffline: clearAllFavItems error → $e');
    }
  }

  Future<void> getOfflineFavList() async {
    try {
      final offlineList = await _readList();
      final unselectedList = await _readUnselectedList();
      final categories = _nonEmptyCategories(
        await _readCategories(),
        offlineList,
      );
      debugPrint('offline fav list length : ${offlineList.length}');
      debugPrint('unselected fav list length : ${unselectedList.length}');
      state = state.copyWith(
        listingModelList: offlineList,
        unselectedFavList: unselectedList,
        categories: categories,
        selectedCategory: _resolveSelected(state.selectedCategory, categories),
        stateConstant: StateConstant.success,
      );
    } catch (error) {
      debugPrint('getOfflineFavList exception: $error');
    }
  }

  /// Call this after successfully syncing [unselectedFavList] with the server
  /// to clear the persisted queue.
  Future<void> clearUnselectedFavList() async {
    await _writeUnselectedList([]);
    state = state.copyWith(unselectedFavList: []);
  }
}
