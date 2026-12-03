import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:locale/localizations.dart';
import 'package:template_c/offline/core/box_constant.dart';
import 'package:preference_manager/hive_service.dart';
import 'package:template_c/offline/offline_bottom_nav/presentation/offline_nav_item.dart';
import 'package:template_c/offline/offline_bottom_nav/registry/offline_bottom_nav_registry.dart';
import 'package:template_c/offline/offline_bottom_nav/state/offline_bottom_nav_state.dart';
import 'package:template_c/offline/offline_router/offline_route_constant.dart';
import 'package:template_c/router/route_constant.dart';
import 'package:theme/theme.dart';

final offlineBottomNavControllerProvider =
    NotifierProvider.autoDispose<
      OfflineBottomNavController,
      OfflineBottomNavState
    >(() => OfflineBottomNavController());

class OfflineBottomNavController extends Notifier<OfflineBottomNavState> {
  // Maps the backend's action-target slug (used as the cache key by
  // BottomNavigationController._cacheNavConfig) to the internal offline
  // registry key, since the two keyspaces don't otherwise line up.
  static final Map<String, String> _slugToOfflineKey = {
    RouteConstant.fav.name: OfflineRouteConstant.favOfflineScreen.name,
  };

  // Built-in app tabs. `label` holds a translation key, resolved via `.tr`
  // at consumption time in [_buildState] (not here — locale may not be
  // initialized yet when these statics are first evaluated, and resolving
  // once would freeze the label at the wrong language).
  // Feature tabs from [offlineFeatureRouteRegistry] are appended after these.
  static final List<OfflineNavItem> _appNavItems = [
    OfflineNavItem(
      key: OfflineRouteConstant.favOfflineScreen.name,
      icon: Icons.favorite_border,
      label: 'favorites',
    ),
  ];

  @override
  OfflineBottomNavState build() {
    final initial = _buildState(cachedLabels: const {}, cachedUrls: const {});
    // Kick off async icon-URL load; updates state once Hive returns.
    Future.microtask(_loadCachedIcons);
    return initial;
  }

  Future<void> _loadCachedIcons() async {
    try {
      final raw = await HiveService.instance.get<dynamic>(
        BoxKey.templateC.name,
        BoxItemKeyConstant.bottomNavConfigKey.name,
      );
      if (raw is! List) return;
      final cachedLabels = <String, String>{};
      final cachedUrls = <String, String>{};
      for (final entry in raw) {
        if (entry is Map) {
          final slug = entry['slug']?.toString();
          if (slug == null || slug.isEmpty) continue;
          final key = _slugToOfflineKey[slug] ?? slug;

          final label = entry['label']?.toString();
          if (label != null && label.isNotEmpty) {
            cachedLabels[key] = label;
          }

          final url = entry['iconUrl']?.toString();
          if (url != null && url.isNotEmpty) {
            cachedUrls[key] = url;
          }
        }
      }
      if (cachedLabels.isEmpty && cachedUrls.isEmpty) return;
      state = _buildState(
        cachedLabels: cachedLabels,
        cachedUrls: cachedUrls,
      ).copyWith(selectedIndex: state.selectedIndex);
    } catch (e) {
      debugPrint('offline nav: _loadCachedIcons error → $e');
    }
  }

  OfflineBottomNavState _buildState({
    required Map<String, String> cachedLabels,
    required Map<String, String> cachedUrls,
  }) {
    final favouritesEnabled = ref.read(isFavouritesEnabledProvider);
    final appItems = _appNavItems
        .where((item) => offlineBottomNavRegistry.containsKey(item.key))
        .where(
          (item) =>
              favouritesEnabled ||
              item.key != OfflineRouteConstant.favOfflineScreen.name,
        )
        .map(
          (item) => OfflineNavItem(
            key: item.key,
            label: cachedLabels[item.key] ?? item.label.tr,
            icon: item.icon,
            iconUrl: cachedUrls[item.key],
          ),
        )
        .toList();

    final featureItems = offlineBottomNavRegistry.keys
        .where((k) => !_appNavItems.any((i) => i.key == k))
        .map((slug) {
          return OfflineNavItem(
            key: slug,
            label: cachedLabels[slug] ?? slug,
            iconUrl: cachedUrls[slug],
          );
        })
        .toList();

    final navItems = [...appItems, ...featureItems];

    final screenList = navItems
        .map((item) => offlineBottomNavRegistry[item.key] as Widget)
        .toList();

    return OfflineBottomNavState(
      selectedIndex: 0,
      screenList: screenList,
      navItems: navItems,
    );
  }

  void updateSelectedIndex(int index) {
    state = state.copyWith(selectedIndex: index);
  }
}
