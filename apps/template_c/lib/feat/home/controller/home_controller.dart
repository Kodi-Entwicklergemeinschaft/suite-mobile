import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_c/core/constant/state_constant.dart';

import 'package:template_c/feat/home/constants/home_screen_constant.dart';
import 'package:template_c/feat/home/controller/expandable_section_controller.dart';
import 'package:template_c/feat/home/domain/usecases/get_home_config_usecase.dart';
import 'package:template_c/feat/home/state/home_state.dart';
import 'package:template_c/feat/home/widgets/home_tab_bar_widget.dart';
import 'package:template_c/feat/home/widgets/listing/listing_family_key.dart';
import 'package:template_c/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_c/feat/interest/services/interest_service.dart';
import 'package:template_c/feat/listing/controller/listing_controller.dart';
import 'package:template_c/feat/listing/controller/listing_screen_controller.dart';
import 'package:template_c/feat/listing/data/models/listing_filter_model.dart';

final homeControllerProvider =
    NotifierProvider.autoDispose<HomeController, HomeState>(
      () => HomeController(),
    );

class HomeController extends Notifier<HomeState> {
  @override
  HomeState build() {
    return const HomeState(activeTab: null, components: []);
  }

  Future<void> loadHomeConfig() async {
    state = state.copyWith(
      configState: StateConstant.loading,
      hasSelectedInterestsLoaded: false,
    );
    final result = await ref
        .read(getHomeConfigUseCaseProvider)
        .call(const NoParams());
    result.fold(
      (error) {
        debugPrint('HomeController: home config error: $error');
        state = state.copyWith(configState: StateConstant.error);
      },
      (config) => state = state.copyWith(
        components: config.components,
        configState: StateConstant.success,
      ),
    );
    await _refreshHasSelectedInterests();
  }

  /// Reads whether the user currently has any interests selected, once per
  /// home load — shared by every day-tab's split section so each one
  /// doesn't independently re-query it.
  Future<void> _refreshHasSelectedInterests() async {
    final result = await ref
        .read(interestServiceProvider)
        .getSelectedInterest();
    result.fold(
      (error) => debugPrint('HomeController: selected interest error: $error'),
      (response) {
        final hasInterests =
            (response.data?.subcategoryIds?.isNotEmpty) ?? false;
        state = state.copyWith(
          hasSelectedInterests: hasInterests,
          hasSelectedInterestsLoaded: true,
        );
      },
    );
  }

  /// Refreshes home config first, then returns (familyKey, freshFilter) pairs
  /// for all currently visible components so callers can re-fetch with the
  /// latest filter from the API — not the stale filter cached in state.
  Future<List<({String key, ListingFilterModel filter})>>
  refreshDefaultView() async {
    await loadHomeConfig();
    return state.components
        .where((c) => c.visible)
        .map(
          (c) => (
            key: ListingFamilyKey.of(c.variant, c.uniqueKey),
            filter: c.toListingFilter(),
          ),
        )
        .toList();
  }

  void selectTab(HomeTab tab) {
    if (state.activeTab == tab) {
      state = state.copyWith(clearTab: true, clearDateRange: true);
    } else {
      state = state.copyWith(activeTab: tab, clearDateRange: true);
    }
  }

  void selectDateRange(DateTimeRange range) {
    state = state.copyWith(
      activeTab: HomeTab.customDate,
      selectedDateRange: range,
    );
  }

  void clearDateSelection() {
    state = state.copyWith(clearTab: true, clearDateRange: true);
  }

  /// dayKey for a given [HomeTab], matching the keys used to build each
  /// day-tab's [HomeSingleDayView] / `HomeEventSplitSection` family keys.
  /// Returns null for [HomeTab.customDate] with no active range, and for
  /// [HomeTab.siebenTage] (covers 7 days, see [SevenDaysView.days]).
  String? _dayKeyFor(HomeTab tab) {
    switch (tab) {
      case HomeTab.heute:
        return 'heute';
      case HomeTab.morgen:
        return 'morgen';
      case HomeTab.siebenTage:
        return null;
      case HomeTab.customDate:
        final range = state.selectedDateRange;
        if (range == null) return null;
        String pad(int n) => n.toString().padLeft(2, '0');
        final from = range.start;
        final to = range.end;
        return 'custom_${from.year}${pad(from.month)}${pad(from.day)}'
            '_${to.year}${pad(to.month)}${pad(to.day)}';
    }
  }

  /// Called after the user changes their selected interests or location.
  ///
  /// Bumps [HomeState.resetGeneration] (the day-tab `LazyIndexedStack`'s
  /// `resetKey`) so inactive day tabs unmount and refetch lazily on next
  /// visit, instead of refreshing all 7 tabs' 14 section queries eagerly.
  /// The active tab stays mounted, so it's refreshed explicitly here.
  Future<void> refreshAfterLocationOrInterestChange() async {
    final freshComponents = await refreshDefaultView();

    state = state.copyWith(resetGeneration: state.resetGeneration + 1);

    final activeTab = state.activeTab;
    final activeDayKey = activeTab != null ? _dayKeyFor(activeTab) : null;
    // "Sieben Tage" refreshes all 7 days' providers, not just one dayKey.
    final sevenDaysKeys = activeTab == HomeTab.siebenTage
        ? _sevenDaysKeys()
        : const <String>[];

    await Future.wait([
      // Home components: re-fetch with fresh filter from API
      for (final entry in freshComponents)
        ref
            .read(listingControllerProvider(entry.key).notifier)
            .refreshWithFilter(entry.filter),
      // Bottom-nav category/subcategory tabs — unaffected by the day-tab
      // reset, kept eager as before.
      for (final key in BottomNavigationController.activeListingKeys)
        ref.read(listingScreenControllerProvider(key).notifier).refresh(),
      // Only the currently-active day tab's two split-section providers —
      // the reset above keeps it mounted, so it needs an explicit refresh.
      if (activeDayKey != null) ...[
        ref
            .read(
              expandableSectionControllerProvider(
                ListingFamilyKey.interestSection(activeDayKey),
              ).notifier,
            )
            .refresh(),
        ref
            .read(
              expandableSectionControllerProvider(
                ListingFamilyKey.othersSection(activeDayKey),
              ).notifier,
            )
            .refresh(),
      ],
      for (final dayKey in sevenDaysKeys) ...[
        ref
            .read(
              expandableSectionControllerProvider(
                ListingFamilyKey.interestSection(dayKey),
              ).notifier,
            )
            .refresh(),
        ref
            .read(
              expandableSectionControllerProvider(
                ListingFamilyKey.othersSection(dayKey),
              ).notifier,
            )
            .refresh(),
      ],
    ]);
  }

  /// The 7 dayKeys shown by "Sieben Tage" — matches `SevenDaysView.days()`.
  List<String> _sevenDaysKeys() => [
    'heute',
    'morgen',
    for (final day in HomeWeekDay.rollingDays()) day.filterKey,
  ];
}
