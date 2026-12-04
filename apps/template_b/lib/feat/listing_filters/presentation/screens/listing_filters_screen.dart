import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:locale/localizations.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/core/providers/scroll_appbar_notifier.dart';
import 'package:template_b/feat/bottom_navigation/presentation/auth_required_nav_screen.dart';
import '../../controllers/listing_filter_selection_state.dart';
import '../../controllers/listing_filters_draft_provider.dart';
import '../../data/models/listing_page_filters_response_model.dart';

final _listingFiltersScrollProvider =
    NotifierProvider.autoDispose<ScrollAppBarNotifier, bool>(
      () => ScrollAppBarNotifier(),
    );

const String _timeFilterGroupType = 'time';
const String _singleSelectGroupType = 'singleselect';
const String _timePeriodGroupType = 'timeperiod';
const String _fromDateOptionKey = 'eventStartFrom';
const String _toDateOptionKey = 'eventStartTo';
const String _customDateOptionKey = 'custom_date';

class ListingFiltersScreenParams {
  final List<ListingFilterGroupModel> filterGroups;
  final ListingFilterSelectionState initialSelected;
  final ValueChanged<ListingFilterSelectionState> onApply;

  const ListingFiltersScreenParams({
    required this.filterGroups,
    required this.initialSelected,
    required this.onApply,
  });
}

/// Full-screen replacement for the old modal bottom sheet, rendering
/// config-driven listing filter groups. Group `type` decides rendering and
/// selection behavior:
/// - `time`: single-select preset chips (today/this_week/...), resolved to a
///   concrete date range client-side. The `custom_date` option within this
///   group opens the same single-date calendar as `timeperiod`, but for
///   exactly one day rather than a from/to range.
/// - `timeperiod`: a `From Date`/`To Date` pair of date-pickers (option keys
///   `eventStartFrom`/`eventStartTo`).
/// - `singleselect`: chips where picking one clears any other selection in
///   the same group.
/// - anything else (`multiselect` and unrecognized types): multi-select chips.
///
/// The back button discards any unapplied taps — only the bottom Apply
/// button (disabled while nothing is selected) commits the selection back
/// to the caller.
class ListingFiltersScreen extends BaseStatefulWidget {
  final ListingFiltersScreenParams params;

  const ListingFiltersScreen({super.key, required this.params});

  @override
  ConsumerState<ListingFiltersScreen> createState() =>
      _ListingFiltersScreenState();
}

class _ListingFiltersScreenState
    extends BaseStatefulWidgetState<ListingFiltersScreen> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    // Deferred — Riverpod disallows mutating a provider synchronously from
    // initState (still considered "mid widget-tree-build"), same reasoning
    // as the Future.microtask usage in locality_filter_screen.dart.
    Future.microtask(
      () => ref
          .read(listingFiltersDraftProvider.notifier)
          .seed(widget.params.initialSelected),
    );
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    ref
        .read(_listingFiltersScrollProvider.notifier)
        .update(_scrollController.offset > 0);
  }

  bool _hasSelectionFrom(ListingFilterSelectionState draft) =>
      draft.genericSelections.values.any((s) => s.isNotEmpty) ||
      draft.timeFilterKey != null ||
      draft.customFromDate != null ||
      draft.customToDate != null;

  void _toggleMultiSelect(
    ListingFilterGroupModel group,
    ListingFilterOptionModel option,
  ) {
    final optionKey = option.key;
    if (optionKey == null) return;
    final optionKeysInGroup = group.options
        .map((o) => o.key)
        .whereType<String>()
        .toList();
    ref
        .read(listingFiltersDraftProvider.notifier)
        .toggleMultiSelect(group.key ?? '', optionKey, optionKeysInGroup);
  }

  // Guests are blocked from any option with `requireLogin: true`.
  void _selectSingleSelect(String groupKey, ListingFilterOptionModel option) {
    if (option.requireLogin == true && !ref.read(authStateProvider)) {
      showGuestSignInDialog(context);
      return;
    }
    ref
        .read(listingFiltersDraftProvider.notifier)
        .selectSingleSelectOption(groupKey, option);
  }

  Future<void> _selectTimeOption(
    BuildContext context,
    ListingFilterOptionModel option,
  ) async {
    final optionKey = option.key;
    if (optionKey == null) return;
    final notifier = ref.read(listingFiltersDraftProvider.notifier);

    if (optionKey == _customDateOptionKey) {
      final draft = ref.read(listingFiltersDraftProvider);
      // Re-tapping the already-selected custom date deselects it, matching
      // the toggle behavior of every other time chip.
      if (draft.timeFilterKey == _customDateOptionKey) {
        notifier.clearCustomDateSelection();
        return;
      }
      final picked = await CommonCalendar.show<DateTime>(
        context,
        initialDate: draft.customDate ?? DateTime.now(),
        selectionMode: CalendarSelectionMode.single,
      );
      if (picked == null || !mounted) return;
      notifier.setCustomDate(picked, timeFilterKey: _customDateOptionKey);
      return;
    }

    notifier.selectTimeOption(optionKey);
  }

  Future<void> _pickFromDate(BuildContext context) async {
    final draft = ref.read(listingFiltersDraftProvider);
    final picked = await CommonCalendar.show<DateTime>(
      context,
      initialDate: draft.customFromDate ?? DateTime.now(),
      selectionMode: CalendarSelectionMode.single,
    );
    if (picked == null || !mounted) return;
    ref.read(listingFiltersDraftProvider.notifier).setCustomFromDate(picked);
  }

  Future<void> _pickToDate(BuildContext context) async {
    final draft = ref.read(listingFiltersDraftProvider);
    if (draft.customFromDate == null) {
      AppSnackBar.showError(context, 'select_from_date_first'.tr);
      return;
    }
    final picked = await CommonCalendar.show<DateTime>(
      context,
      initialDate: draft.customToDate ?? draft.customFromDate!,
      selectionMode: CalendarSelectionMode.single,
      minSelectableDate: draft.customFromDate,
    );
    if (picked == null || !mounted) return;
    ref.read(listingFiltersDraftProvider.notifier).setCustomToDate(picked);
  }

  // Reset is an immediate action, not a deferred change like the other
  // taps on this screen — it commits right away (clearing the listing's
  // active filter too) rather than waiting for Apply, so backing out
  // afterwards can't silently restore the selection that was just reset.
  void _reset() {
    ref.read(listingFiltersDraftProvider.notifier).reset();
    widget.params.onApply(const ListingFilterSelectionState());
  }

  void _apply() {
    widget.params.onApply(ref.read(listingFiltersDraftProvider));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final draft = ref.watch(listingFiltersDraftProvider);
    final isScrolled = ref.watch(_listingFiltersScrollProvider);
    final hasSelection = _hasSelectionFrom(draft);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: isScrolled
            ? colorScheme.primary.withValues(alpha: 0.1)
            : Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Semantics(
          button: true,
          label: 'back_button_label'.tr,
          child: IconButton(
            onPressed: () => context.pop(),
            icon: ExcludeSemantics(
              child: Icon(Icons.arrow_back, color: colorScheme.onSurface),
            ),
          ),
        ),
        title: CommonText(
          titleText: 'filter'.tr,
          textStyle: TextStyle(
            fontSize: 20.sp,
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
        actions: [
          Semantics(
            button: true,
            label: 'reset'.tr,
            child: IconButton(
              onPressed: hasSelection ? _reset : null,
              icon: ExcludeSemantics(
                child: Icon(
                  Icons.refresh,
                  color: hasSelection
                      ? colorScheme.primary
                      : colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                child: Column(
                  children: widget.params.filterGroups
                      .map((group) => _buildGroupSection(group, draft))
                      .toList(),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
              child: AppButton(
                'applyFilters'.tr,
                mainAxisSize: MainAxisSize.max,
                disabled: !hasSelection,
                disabledBackgroundColor: colorScheme.primary.withValues(
                  alpha: 0.3,
                ),
                onPressed: _apply,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupSection(
    ListingFilterGroupModel group,
    ListingFilterSelectionState draft,
  ) {
    switch (group.type) {
      case _timeFilterGroupType:
        return _TimeFilterGroupSection(
          group: group,
          selectedKey: draft.timeFilterKey,
          customDate: draft.customDate,
          onSelect: (option) => _selectTimeOption(context, option),
        );
      case _timePeriodGroupType:
        return _TimePeriodGroupSection(
          group: group,
          fromDate: draft.customFromDate,
          toDate: draft.customToDate,
          onPickFromDate: () => _pickFromDate(context),
          onPickToDate: () => _pickToDate(context),
        );
      case _singleSelectGroupType:
        return _FilterGroupSection(
          group: group,
          selected: draft.genericSelections[group.key] ?? const <String>{},
          onToggle: (option) => _selectSingleSelect(group.key ?? '', option),
        );
      default:
        return _FilterGroupSection(
          group: group,
          selected: draft.genericSelections[group.key] ?? const <String>{},
          onToggle: (option) => _toggleMultiSelect(group, option),
        );
    }
  }
}

class _FilterGroupSection extends StatelessWidget {
  const _FilterGroupSection({
    required this.group,
    required this.selected,
    required this.onToggle,
  });

  final ListingFilterGroupModel group;
  final Set<String> selected;
  final ValueChanged<ListingFilterOptionModel> onToggle;

  @override
  Widget build(BuildContext context) {
    final options = group.options
        .where((o) => o.key != null && o.key!.isNotEmpty)
        .toList();
    if (options.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: 24.h),
      child: Column(
        children: [
          if (group.label != null && group.label!.isNotEmpty) ...[
            CommonText(
              titleText: group.label!,
              textAlign: TextAlign.center,
              textStyle: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
            SizedBox(height: 16.h),
          ],
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10.w,
            runSpacing: 10.h,
            children: options
                .map(
                  (option) => FilterChipWidget(
                    label: option.label ?? option.key!,
                    isSelected: selected.contains(option.key),
                    onTap: () => onToggle(option),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _TimeFilterGroupSection extends StatelessWidget {
  const _TimeFilterGroupSection({
    required this.group,
    required this.selectedKey,
    required this.customDate,
    required this.onSelect,
  });

  final ListingFilterGroupModel group;
  final String? selectedKey;
  final DateTime? customDate;
  final ValueChanged<ListingFilterOptionModel> onSelect;

  @override
  Widget build(BuildContext context) {
    final options = group.options
        .where((o) => o.key != null && o.key!.isNotEmpty)
        .toList();
    if (options.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: 24.h),
      child: Column(
        children: [
          if (group.label != null && group.label!.isNotEmpty) ...[
            CommonText(
              titleText: group.label!,
              textAlign: TextAlign.center,
              textStyle: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
            SizedBox(height: 16.h),
          ],
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10.w,
            runSpacing: 10.h,
            children: options.map((option) {
              final isSelected = selectedKey == option.key;
              // Once picked, the custom date chip shows the chosen day
              // instead of the static "Custom Date" label, same as the
              // timeperiod chips do for their From/To values.
              final label =
                  option.key == _customDateOptionKey &&
                      isSelected &&
                      customDate != null
                  ? DateFormat('dd MMM yyyy').format(customDate!)
                  : option.label ?? option.key!;
              return FilterChipWidget(
                label: label,
                isSelected: isSelected,
                onTap: () => onSelect(option),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Renders a `timeperiod` group's `eventStartFrom`/`eventStartTo` options as
/// two chips (same `FilterChipWidget` as every other group) — unselected
/// shows the option's label ("From Date"/"To Date"), selected shows the
/// picked date and swaps to the selected chip styling. Looks up each option
/// by key rather than assuming array order, since the backend sends both
/// options generically.
class _TimePeriodGroupSection extends StatelessWidget {
  const _TimePeriodGroupSection({
    required this.group,
    required this.fromDate,
    required this.toDate,
    required this.onPickFromDate,
    required this.onPickToDate,
  });

  final ListingFilterGroupModel group;
  final DateTime? fromDate;
  final DateTime? toDate;
  final VoidCallback onPickFromDate;
  final VoidCallback onPickToDate;

  @override
  Widget build(BuildContext context) {
    ListingFilterOptionModel? findOption(String key) {
      for (final option in group.options) {
        if (option.key == key) return option;
      }
      return null;
    }

    final fromOption = findOption(_fromDateOptionKey);
    final toOption = findOption(_toDateOptionKey);
    if (fromOption == null && toOption == null) return const SizedBox.shrink();

    String chipLabel(String? fallback, DateTime? value) => value != null
        ? DateFormat('dd MMM yyyy').format(value)
        : fallback ?? '';

    return Padding(
      padding: EdgeInsets.only(bottom: 24.h),
      child: Column(
        children: [
          if (group.label != null && group.label!.isNotEmpty) ...[
            CommonText(
              titleText: group.label!,
              textAlign: TextAlign.center,
              textStyle: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
            SizedBox(height: 16.h),
          ],
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10.w,
            runSpacing: 10.h,
            children: [
              if (fromOption != null)
                FilterChipWidget(
                  label: chipLabel(fromOption.label, fromDate),
                  isSelected: fromDate != null,
                  onTap: onPickFromDate,
                ),
              if (toOption != null)
                FilterChipWidget(
                  label: chipLabel(toOption.label, toDate),
                  isSelected: toDate != null,
                  onTap: onPickToDate,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
