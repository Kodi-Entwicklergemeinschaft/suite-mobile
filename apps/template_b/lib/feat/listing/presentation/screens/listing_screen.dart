import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/core/utils/listing_utils.dart';
import 'package:common_components/common_components.dart';
import 'package:locale/localizations.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/listing_model.dart';
import '../../data/models/listing_filter_model.dart';
import '../../controllers/listing_provider.dart';
import '../widgets/listing_item_widget.dart';
import '../widgets/listing_locality_separator.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/listing_filters/data/models/listing_page_filters_response_model.dart';
import 'package:template_b/feat/listing_filters/controllers/listing_filters_provider.dart';
import 'package:template_b/feat/listing_filters/controllers/listing_filter_selection_state.dart';
import 'package:template_b/feat/listing_filters/presentation/screens/listing_filters_screen.dart';
import 'package:template_b/feat/listing_filters/utils/time_filter_resolver.dart';

import 'dart:developer' as dev;
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ListingScreenParams {
  final String categorySlug;
  final bool isSearch;
  final String? title;
  final bool showBackButton;
  final bool isBottomBar;

  ListingScreenParams({
    this.categorySlug = '',
    this.isSearch = false,
    this.title,
    this.showBackButton = true,
    this.isBottomBar = false,
  });

  factory ListingScreenParams.fromRawConfig(Map<String, dynamic>? rawConfig) {
    return ListingScreenParams(
      categorySlug:
          (rawConfig?['categorySlug'] as String?) ??
          (rawConfig?['category'] as String?) ??
          '',
      isSearch: rawConfig?['isSearch'] as bool? ?? false,
      title: rawConfig?['title'] as String?,
      isBottomBar: rawConfig?['isBottomBar'] as bool? ?? false,
    );
  }
}

/// Full screen listing with search, filter, and infinite scroll pagination
class ListingScreen extends BaseStatefulWidget {
  final ListingScreenParams? params;

  const ListingScreen({super.key, this.params});

  @override
  String get screenName => AppRouteConstants.featureListing.name;

  @override
  ConsumerState<ListingScreen> createState() => _ListingScreenState();
}

class _ListingScreenState extends BaseStatefulWidgetState<ListingScreen> {
  late ScrollController _scrollController;
  late TextEditingController _searchController;
  late FocusNode _searchFocusNode;
  late String _familyKey;
  late bool _isSearch;
  Timer? _searchDebounce;
  String _lastSearchQuery = ''; // Track last search to prevent duplicate calls

  @override
  void initState() {
    super.initState();
    _isSearch = widget.params?.isSearch ?? false;
    final isBottomBar = widget.params?.isBottomBar ?? false;
    _familyKey = _isSearch
        ? 'search_screen'
        : isBottomBar
        ? 'bottom_${widget.params?.categorySlug}_screen'
        : '${widget.params?.categorySlug}_screen';
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    _searchController = TextEditingController();
    _searchController.addListener(_onSearchChanged);
    _searchFocusNode = FocusNode();

    // Initialize filter with categorySlug if not in search mode
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isSearch) {
        ref
            .read(listingFilterProviderFamily(_familyKey).notifier)
            .updateFilter(ListingFilterModel(isSearch: true));
        _searchFocusNode.requestFocus();
      } else {
        final slug = widget.params?.categorySlug ?? '';
        if (slug.isNotEmpty) {
          ref
              .read(listingFilterProviderFamily(_familyKey).notifier)
              .updateFilter(ListingFilterModel(categorySlug: slug));
        }
      }
    });
  }

  /// Handle search input with debounce (500ms delay)
  /// Only searches with 3+ characters minimum
  void _onSearchChanged() {
    final query = _searchController.text.trim();

    // Cancel any pending search
    _searchDebounce?.cancel();

    // If less than 3 characters
    if (query.length < 3) {
      // Only reset if query was not empty before (to prevent duplicate calls)
      if (query.isEmpty && _lastSearchQuery.isNotEmpty && mounted) {
        _lastSearchQuery = '';
        ref
            .read(listingProviderFamily(_familyKey).notifier)
            .clearSearch(
              categorySlug: _isSearch ? null : widget.params?.categorySlug,
            );
      } else if (query.isEmpty) {
        _lastSearchQuery = '';
      }
      return;
    }

    // Debounce search for 3+ characters (wait 500ms after user stops typing)
    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted && _lastSearchQuery != query) {
        _lastSearchQuery = query;
        ref
            .read(listingProviderFamily(_familyKey).notifier)
            .search(
              query,
              categorySlug: _isSearch ? null : widget.params?.categorySlug,
              isSearch: _isSearch ? true : null,
            );
      }
    });
  }

  /// Internal handler for listing item tap
  /// Navigates to detail screen with listing ID
  void _handleListingTap(ListingModel listing) {
    openListing(context, ref, listing);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    // Check if user scrolled to bottom (trigger at 80% of scroll)
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      // Only load more if not already loading and there are more pages
      final state = ref.read(listingProviderFamily(_familyKey));
      if (!state.isLoadingMore && state.hasNextPage) {
        ref
            .read(listingProviderFamily(_familyKey).notifier)
            .loadNextPage(
              categorySlug: _isSearch ? null : widget.params?.categorySlug,
            );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        final theme = Theme.of(context);
        final listingState = ref.watch(listingProviderFamily(_familyKey));

        ref.listen(homeProvider.select((s) => s.localityToggleVersion), (
          previous,
          next,
        ) {
          dev.log(
            '[ListingScreen] locality toggle API succeeded — key: $_familyKey | version: $previous → $next',
          );
          ref
              .read(listingProviderFamily(_familyKey).notifier)
              .refresh(
                categorySlug: _isSearch ? null : widget.params?.categorySlug,
              );
        });

        return _buildScaffold(context, ref, theme, listingState);
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    WidgetRef ref,
    ThemeData theme,
    dynamic listingState,
  ) {
    // Use custom title from params if provided, otherwise use default
    final appBarTitle = _isSearch
        ? 'search'.tr
        : (widget.params?.title ?? 'listingTitle'.tr);

    final categorySlug = widget.params?.categorySlug ?? '';
    final filterGroups = (!_isSearch && categorySlug.isNotEmpty)
        ? ref
                  .watch(
                    listingPageFiltersProviderFamily((
                      categorySlug: categorySlug,
                      subcategorySlug: null,
                    )),
                  )
                  .value ??
              const <ListingFilterGroupModel>[]
        : const <ListingFilterGroupModel>[];

    // Watched (not just read) so this autoDispose provider stays alive for
    // as long as this screen is mounted — surviving push/pop to a
    // sub-screen (e.g. listing detail) — but resets once this screen itself
    // is torn down, instead of persisting stale selections indefinitely.
    // The icon itself stays fixed regardless of selection.
    ref.watch(listingFiltersSelectionProviderFamily(_familyKey));

    // Same keep-alive treatment for the actual query filter (groupFilters,
    // eventStartFrom/To, search, etc.). Without a watcher, this autoDispose
    // provider tears down right after each ref.read() — e.g. immediately
    // after the filters sheet applies a filter — resetting to a blank
    // ListingFilterModel() before pull-to-refresh ever runs. refresh() reads
    // ListingState.filter as its source of truth, which is only repopulated
    // from this provider inside loadListings(), so losing it here silently
    // drops the applied filters from the next refresh's API call.
    ref.watch(listingFilterProviderFamily(_familyKey));

    final separatorInfo = computeLocalitySeparator(
      listingState.items,
      listingState.data?.hasSeparateSections,
    );

    return Scaffold(
      appBar: CommonAppBar(
        title: appBarTitle,
        showBackButton: widget.params?.showBackButton ?? true,
        actions: filterGroups.isNotEmpty
            ? [
                Semantics(
                  button: true,
                  label: 'filter_icon_label'.tr,
                  child: IconButton(
                    onPressed: () =>
                        _openFiltersSheet(context, ref, filterGroups),
                    icon: const ExcludeSemantics(
                      child: Icon(Icons.filter_list),
                    ),
                  ),
                ),
              ]
            : null,
      ),
      body: Column(
        children: [
          // Search bar with filter button (hide filter in search mode)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
            child: Row(
              children: [
                Expanded(
                  child: SearchBarWidget(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    borderRadius: 4,
                    showBorder: true,
                    borderColor: Theme.of(context).colorScheme.outlineVariant,
                    filled: false,
                    permanentSuffixIcon: Icon(
                      Icons.search,
                      color: theme.colorScheme.inverseSurface,
                      size: 23.r,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Content - show loading or listview with all states inside
          Expanded(
            child: listingState.data == null
                ? (listingState.isLoading
                      ? const CommonCircularProgessIndicator()
                      : const SizedBox.shrink())
                : Semantics(
                    liveRegion: listingState.items.isEmpty,
                    label: listingState.items.isEmpty
                        ? (listingState.error != null
                              ? 'errorTitle'.tr
                              : 'noResults'.tr)
                        : null,
                    child: CommonRefreshableListView<ListingModel>(
                      items: listingState.items,
                      hasNextPage: listingState.hasNextPage,
                      isLoadingMore: listingState.isLoadingMore,
                      error: listingState.error,
                      emptyMessage: 'noResults'.tr,
                      errorMessage: 'errorTitle'.tr,
                      scrollController: _scrollController,
                      onRefresh: () => ref
                          .read(listingProviderFamily(_familyKey).notifier)
                          .refresh(
                            categorySlug: _isSearch
                                ? null
                                : widget.params?.categorySlug,
                          ),
                      itemBuilder: (context, listing, index) =>
                          buildListingRowWithLocalitySeparator(
                            separatorInfo: separatorInfo,
                            index: index,
                            itemWidget: ListingItemWidget(
                              listing: listing,
                              onTap: () => _handleListingTap(listing),
                              searchedString: _lastSearchQuery.isEmpty
                                  ? null
                                  : _lastSearchQuery,
                            ),
                          ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _openFiltersSheet(
    BuildContext context,
    WidgetRef ref,
    List<ListingFilterGroupModel> filterGroups,
  ) {
    final currentSelected = ref.read(
      listingFiltersSelectionProviderFamily(_familyKey),
    );
    context.pushNamed(
      AppRouteConstants.listingFilters.name,
      extra: ListingFiltersScreenParams(
        filterGroups: filterGroups,
        initialSelected: currentSelected,
        onApply: (ListingFilterSelectionState selected) {
          ref
              .read(listingFiltersSelectionProviderFamily(_familyKey).notifier)
              .setSelected(selected);
          final currentFilter = ref.read(
            listingFilterProviderFamily(_familyKey),
          );
          final range = resolveTimeFilterRange(
            timeFilterKey: selected.timeFilterKey,
            customDate: selected.customDate,
          );
          // A `timeperiod` custom range (From/To date pickers) takes
          // precedence over a `time` preset (today/this_week/...) — a
          // category exposes one or the other, not both, but guard against
          // both being set anyway.
          final eventStartFrom = selected.customFromDate ?? range?.from;
          final eventStartTo = selected.customToDate ?? range?.to;
          // Groups resolved via queryParams (e.g. "My Events") skip groupFilters.
          final groupFilters = {
            for (final entry in selected.genericSelections.entries)
              if (entry.value.isNotEmpty &&
                  (selected.extraQueryParamsByGroup[entry.key]?.isEmpty ??
                      true))
                entry.key: entry.value.toList(),
          };
          final extraQueryParams = <String, String>{
            for (final entry in selected.extraQueryParamsByGroup.entries)
              ...entry.value,
          };
          ref
              .read(listingProviderFamily(_familyKey).notifier)
              .updateFilter(
                currentFilter.copyWith(
                  groupFilters: groupFilters,
                  clearGroupFilters: groupFilters.isEmpty,
                  extraQueryParams: extraQueryParams,
                  clearExtraQueryParams: extraQueryParams.isEmpty,
                  eventStartFrom: eventStartFrom,
                  eventStartTo: eventStartTo,
                  clearEventDates:
                      eventStartFrom == null && eventStartTo == null,
                ),
              );
        },
      ),
    );
  }
}
