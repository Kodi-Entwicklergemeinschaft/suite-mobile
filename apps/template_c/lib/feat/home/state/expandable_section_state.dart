import 'package:template_c/core/constant/state_constant.dart';
import 'package:template_c/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_c/feat/listing/data/models/listing_model.dart';

/// State for [ExpandableSectionController].
///
/// Backs a home-screen split section (e.g. "from your interests" /
/// "more events") that renders a preview inline and expands in place —
/// with pagination — when "See All" is tapped, collapsing again on refresh.
class ExpandableSectionState {
  final StateConstant stateConstant;

  /// Accumulated items across all fetched pages.
  final List<ListingModel> items;

  /// Error message when [stateConstant] is [StateConstant.error].
  final String message;

  final ListingFilterModel? filter;

  /// True while the initial page-1 fetch is in flight.
  final bool isRefreshing;

  /// True while a load-more (page > 1) fetch is in flight.
  final bool isLoadingMore;

  /// Whether the API indicated more pages are available.
  final bool hasMore;

  /// The page that was last successfully fetched.
  final int currentPage;

  /// Whether the section has been expanded past its initial preview via
  /// "See All". Resets to false on [ExpandableSectionController.refresh].
  final bool isExpanded;

  const ExpandableSectionState({
    required this.stateConstant,
    this.items = const [],
    this.message = '',
    this.filter,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.currentPage = 0,
    this.isExpanded = false,
  });

  ExpandableSectionState copyWith({
    StateConstant? stateConstant,
    List<ListingModel>? items,
    String? message,
    ListingFilterModel? filter,
    bool? isRefreshing,
    bool? isLoadingMore,
    bool? hasMore,
    int? currentPage,
    bool? isExpanded,
  }) {
    return ExpandableSectionState(
      stateConstant: stateConstant ?? this.stateConstant,
      items: items ?? this.items,
      message: message ?? this.message,
      filter: filter ?? this.filter,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      isExpanded: isExpanded ?? this.isExpanded,
    );
  }
}
