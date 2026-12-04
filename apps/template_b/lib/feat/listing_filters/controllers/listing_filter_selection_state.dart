/// Current selection across a listing screen's filter groups.
///
/// `genericSelections` maps a filter group's own `key` (e.g. `localityCodes`)
/// to the set of selected option keys within that group — each group is sent
/// to the backend as its own query param (e.g. `localityCodes=old-town`), so the
/// group-key association must survive from selection through to the query.
/// A `singleselect`-type group is still stored as a one-item `Set` here; the
/// UI enforces the single-selection behavior, this state is just the value.
///
/// `timeFilterKey` captures the single active selection for a `time`-type
/// group, which is resolved to concrete dates rather than sent as a raw key.
///
/// `customDate` backs the `time`-type group's `custom_date` option: a single
/// day picked via the same calendar as From/To, only populated when
/// `timeFilterKey == 'custom_date'`.
///
/// `customFromDate`/`customToDate` back a `timeperiod`-type group's two
/// date-picker options (option keys `eventStartFrom`/`eventStartTo`).
///
/// The `time` group and the `timeperiod` group are mutually exclusive on the
/// backend (both ultimately filter by event date), so the draft notifier
/// clears one whenever the other is selected — see
/// `ListingFiltersDraftNotifier.selectTimeOption`/`setCustomFromDate`.
///
/// `extraQueryParamsByGroup` holds the selected option's `queryParams` (if
/// any) per group, merged into the request instead of the group's own
/// key/value pair.
class ListingFilterSelectionState {
  final Map<String, Set<String>> genericSelections;
  final Map<String, Map<String, String>> extraQueryParamsByGroup;
  final String? timeFilterKey;
  final DateTime? customDate;
  final DateTime? customFromDate;
  final DateTime? customToDate;

  const ListingFilterSelectionState({
    this.genericSelections = const <String, Set<String>>{},
    this.extraQueryParamsByGroup = const <String, Map<String, String>>{},
    this.timeFilterKey,
    this.customDate,
    this.customFromDate,
    this.customToDate,
  });

  bool get isEmpty =>
      genericSelections.values.every((s) => s.isEmpty) &&
      extraQueryParamsByGroup.values.every((p) => p.isEmpty) &&
      timeFilterKey == null &&
      customDate == null &&
      customFromDate == null &&
      customToDate == null;

  ListingFilterSelectionState copyWith({
    Map<String, Set<String>>? genericSelections,
    Map<String, Map<String, String>>? extraQueryParamsByGroup,
    String? timeFilterKey,
    bool clearTimeFilterKey = false,
    DateTime? customDate,
    bool clearCustomDate = false,
    DateTime? customFromDate,
    bool clearCustomFromDate = false,
    DateTime? customToDate,
    bool clearCustomToDate = false,
  }) {
    return ListingFilterSelectionState(
      genericSelections: genericSelections ?? this.genericSelections,
      extraQueryParamsByGroup:
          extraQueryParamsByGroup ?? this.extraQueryParamsByGroup,
      timeFilterKey: clearTimeFilterKey
          ? null
          : (timeFilterKey ?? this.timeFilterKey),
      customDate: clearCustomDate ? null : (customDate ?? this.customDate),
      customFromDate: clearCustomFromDate
          ? null
          : (customFromDate ?? this.customFromDate),
      customToDate: clearCustomToDate
          ? null
          : (customToDate ?? this.customToDate),
    );
  }
}
