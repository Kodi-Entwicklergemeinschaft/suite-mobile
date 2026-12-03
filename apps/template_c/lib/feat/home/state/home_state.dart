import 'package:flutter/material.dart';
import 'package:template_c/core/constant/state_constant.dart';
import 'package:template_c/feat/home/data/models/home_config.dart';
import 'package:template_c/feat/home/widgets/home_tab_bar_widget.dart';

class HomeState {
  final HomeTab? activeTab;
  final List<ContentSliderConfig> components;
  final DateTimeRange? selectedDateRange;
  final StateConstant configState;

  /// Whether the user currently has any interests selected — read once via
  /// [HomeController] and shared by every day-tab's [HomeEventSplitSection]
  /// so each one doesn't independently re-query it.
  final bool hasSelectedInterests;

  /// Whether [hasSelectedInterests] reflects a real server answer yet.
  /// Stays false during the window between [configState] turning
  /// `success` and the selected-interests call resolving, so callers can
  /// avoid flashing interest-dependent UI with the `false` default.
  final bool hasSelectedInterestsLoaded;

  /// Bumped on interest/location change to reset the day-tab
  /// `LazyIndexedStack`, unmounting inactive tabs so they refetch lazily
  /// on next visit instead of refreshing all of them eagerly now.
  final int resetGeneration;

  const HomeState({
    required this.activeTab,
    this.components = const [],
    this.selectedDateRange,
    this.configState = StateConstant.loading,
    this.hasSelectedInterests = false,
    this.hasSelectedInterestsLoaded = false,
    this.resetGeneration = 0,
  });

  bool get isConfigLoading => configState == StateConstant.loading;

  HomeState copyWith({
    HomeTab? activeTab,
    bool clearTab = false,
    List<ContentSliderConfig>? components,
    DateTimeRange? selectedDateRange,
    bool clearDateRange = false,
    StateConstant? configState,
    bool? hasSelectedInterests,
    bool? hasSelectedInterestsLoaded,
    int? resetGeneration,
  }) {
    return HomeState(
      activeTab: clearTab ? null : (activeTab ?? this.activeTab),
      components: components ?? this.components,
      selectedDateRange: clearDateRange
          ? null
          : (selectedDateRange ?? this.selectedDateRange),
      configState: configState ?? this.configState,
      hasSelectedInterests: hasSelectedInterests ?? this.hasSelectedInterests,
      hasSelectedInterestsLoaded:
          hasSelectedInterestsLoaded ?? this.hasSelectedInterestsLoaded,
      resetGeneration: resetGeneration ?? this.resetGeneration,
    );
  }
}
