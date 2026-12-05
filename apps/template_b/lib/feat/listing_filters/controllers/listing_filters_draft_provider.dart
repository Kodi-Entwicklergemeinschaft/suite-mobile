import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/listing_page_filters_response_model.dart';
import 'listing_filter_selection_state.dart';

/// Screen-scoped draft for `ListingFiltersScreen`. Deliberately NOT a
/// `.family` keyed off the caller's screen — `ListingFiltersScreen` is
/// reached only via GoRouter `extra` (`ListingFiltersScreenParams`), which
/// carries no caller identity, and exactly one instance of this screen is
/// ever mounted at a time. `.autoDispose` resets the draft the moment the
/// screen is popped (Apply, Reset+back, or plain back).
final listingFiltersDraftProvider =
    NotifierProvider.autoDispose<
      ListingFiltersDraftNotifier,
      ListingFilterSelectionState
    >(() => ListingFiltersDraftNotifier());

class ListingFiltersDraftNotifier
    extends Notifier<ListingFilterSelectionState> {
  @override
  ListingFilterSelectionState build() => const ListingFilterSelectionState();

  /// Must be called once, synchronously, from the owning screen's
  /// `initState` (after `super.initState()`) to seed the draft from
  /// `widget.params.initialSelected` — this notifier has no `ref`-reachable
  /// source for that value, unlike `LocalityFilterDraftNotifier`'s
  /// `homeProvider`.
  void seed(ListingFilterSelectionState initial) {
    state = initial;
  }

  /// Sentinel option key for an aggregate "select everything in this group"
  /// choice — confirmed live against `GET /api/app-config/listing-page-filters
  /// ?category_slug=events`: the `localityCodes` group's "All Locations"
  /// option has `"key": "-"` (a literal hyphen), not a semantic key like
  /// `"all"`.
  static const String allOptionKey = '-';

  /// [optionKeysInGroup] is every option key in this group (including
  /// [allOptionKey], if present) — needed to select/clear everything at
  /// once and to detect when every individual option ends up selected.
  void toggleMultiSelect(
    String groupKey,
    String optionKey,
    List<String> optionKeysInGroup,
  ) {
    final groupSelections = Set<String>.from(
      state.genericSelections[groupKey] ?? const <String>{},
    );
    final individualKeys = optionKeysInGroup.where((k) => k != allOptionKey);

    if (optionKey == allOptionKey) {
      if (groupSelections.contains(allOptionKey)) {
        // "All" was active — deselecting it clears every individual option.
        groupSelections.clear();
      } else {
        // Selecting "All" selects every individual option along with it.
        groupSelections
          ..clear()
          ..addAll(optionKeysInGroup);
      }
    } else if (groupSelections.contains(optionKey)) {
      // Deselecting any single option means "All" can no longer be active.
      groupSelections
        ..remove(optionKey)
        ..remove(allOptionKey);
    } else {
      groupSelections.add(optionKey);
      // Every individual option is now selected — auto-select "All" too.
      if (individualKeys.isNotEmpty &&
          individualKeys.every(groupSelections.contains)) {
        groupSelections.add(allOptionKey);
      }
    }

    final updated = Map<String, Set<String>>.from(state.genericSelections)
      ..[groupKey] = groupSelections;
    state = state.copyWith(genericSelections: updated);
  }

  /// Radio-style selection for a `singleselect` group; also stores the
  /// option's `queryParams`, if any.
  void selectSingleSelectOption(
    String groupKey,
    ListingFilterOptionModel option,
  ) {
    final optionKey = option.key;
    if (optionKey == null) return;
    final current = state.genericSelections[groupKey] ?? const <String>{};
    // Tapping the already-selected option deselects it; picking a
    // different one replaces the whole set (radio behavior).
    final isDeselecting = current.contains(optionKey);
    final updatedSelections = Map<String, Set<String>>.from(
      state.genericSelections,
    )..[groupKey] = isDeselecting ? <String>{} : <String>{optionKey};
    final updatedExtraParams =
        Map<String, Map<String, String>>.from(state.extraQueryParamsByGroup)
          ..[groupKey] = isDeselecting
              ? const <String, String>{}
              : (option.queryParams ?? const <String, String>{});
    state = state.copyWith(
      genericSelections: updatedSelections,
      extraQueryParamsByGroup: updatedExtraParams,
    );
  }

  /// Re-tapping the already-selected custom date deselects it, matching the
  /// toggle behavior of every other time chip.
  void clearCustomDateSelection() {
    state = state.copyWith(clearTimeFilterKey: true, clearCustomDate: true);
  }

  // The `time` group (Today/Tomorrow/Next Week/custom date) and the
  // `timeperiod` group (Date Range From/To) both filter by event date and
  // are mutually exclusive — selecting one clears any active selection in
  // the other, per QA-reported bug where both could be active at once.
  void setCustomDate(DateTime picked, {required String timeFilterKey}) {
    state = state.copyWith(
      timeFilterKey: timeFilterKey,
      customDate: picked,
      clearCustomFromDate: true,
      clearCustomToDate: true,
    );
  }

  void selectTimeOption(String optionKey) {
    if (state.timeFilterKey == optionKey) {
      state = state.copyWith(clearTimeFilterKey: true, clearCustomDate: true);
    } else {
      state = state.copyWith(
        timeFilterKey: optionKey,
        clearCustomDate: true,
        clearCustomFromDate: true,
        clearCustomToDate: true,
      );
    }
  }

  void setCustomFromDate(DateTime picked) {
    // A previously selected To Date that's now before the new From Date is
    // no longer valid — clear it rather than silently keeping an
    // inconsistent range.
    final shouldClearToDate =
        state.customToDate != null && state.customToDate!.isBefore(picked);
    state = state.copyWith(
      customFromDate: picked,
      clearCustomToDate: shouldClearToDate,
      clearTimeFilterKey: true,
      clearCustomDate: true,
    );
  }

  void setCustomToDate(DateTime picked) {
    state = state.copyWith(
      customToDate: picked,
      clearTimeFilterKey: true,
      clearCustomDate: true,
    );
  }

  // Reset is an immediate action, not a deferred change like the other taps
  // on this screen — the screen commits it right away via `onApply` rather
  // than waiting for Apply.
  void reset() {
    state = const ListingFilterSelectionState();
  }
}
