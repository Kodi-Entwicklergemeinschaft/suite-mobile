import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:common_components/common_components.dart' hide shareListing;
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/controllers/listing_detail_provider.dart';
import 'package:template_b/feat/listing/state/listing_detail_state.dart';
import 'package:template_b/feat/listing/presentation/widgets/contact_info_widget.dart';
import 'package:template_b/feat/listing/presentation/widgets/event_info_widget.dart';
import 'package:template_b/feat/listing/presentation/widgets/recurring_dates_widget.dart';
import 'package:locale/localizations.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_carousel_widget.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_poll_widget.dart';
import 'package:template_b/feat/listing/presentation/widgets/created_by_widget.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_city_widget.dart';
import 'package:template_b/feat/listing/presentation/screens/creator_listings_screen.dart';
import 'package:template_b/core/utils/listing_utils.dart';
import 'package:template_b/feat/fav/controller/fav_controller.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:theme/theme.dart';

class ListingDetailScreenParams {
  final String listingId;
  final bool bySlug;

  ListingDetailScreenParams({required this.listingId, this.bySlug = false});

  /// Parses the raw `Map` extra dispatched by action-driven handlers (e.g.
  /// `UploadListingHandler`) — mirrors `ListingScreenParams.fromRawConfig`,
  /// the same convention the `featureListing` route relies on.
  factory ListingDetailScreenParams.fromRawConfig(
    Map<String, dynamic>? rawConfig,
  ) {
    return ListingDetailScreenParams(
      listingId: (rawConfig?['listingId'] as String?) ?? '',
      bySlug: rawConfig?['bySlug'] as bool? ?? false,
    );
  }
}

/// Full detail screen for a single listing
class ListingDetailScreen extends BaseStatefulWidget {
  final String listingId;
  final bool bySlug;

  const ListingDetailScreen({
    super.key,
    required this.listingId,
    this.bySlug = false,
  });

  @override
  String get screenName => AppRouteConstants.featureListingDetail.name;

  @override
  ConsumerState<ListingDetailScreen> createState() =>
      _ListingDetailScreenState();
}

class _ListingDetailScreenState
    extends BaseStatefulWidgetState<ListingDetailScreen> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();

    // Initialize on mount
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(listingDetailProvider(widget.listingId).notifier)
          .fetchListing(widget.listingId, bySlug: widget.bySlug);
    });
  }

  String stripHtmlTags(String htmlString) {
    final document = html_parser.parse(htmlString);
    return document.body?.text ?? "";
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(listingDetailProvider(widget.listingId));

    return Scaffold(
      body: switch ((state.isLoading, state.error, state.listing)) {
        // Loading state
        (true, _, _) => const CommonCircularProgessIndicator(),

        // Error state
        (false, String _, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.error_outline,
                  size: 48,
                  color: theme.colorScheme.error,
                ),
              ),
              SizedBox(height: 16.h),
              CommonText(
                titleText: 'errorTitle'.tr,
                isLiveRegion: true,
                textStyle: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
              SizedBox(height: 8.h),
              AppButton(
                'retryButton'.tr,
                onPressed: () => ref
                    .read(listingDetailProvider(widget.listingId).notifier)
                    .fetchListing(widget.listingId, bySlug: widget.bySlug),
              ),
            ],
          ),
        ),

        // Success state with data
        (false, null, ListingModel listing) => _buildDetailScreen(
          listing,
          theme,
          state,
        ),

        // Empty/initial state
        _ => const SizedBox.shrink(),
      },
    );
  }

  Widget _buildDetailScreen(
    ListingModel listing,
    ThemeData theme,
    ListingDetailState detailState,
  ) {
    final isFavorited = listing.id == null
        ? detailState.isFavorited
        : ref.watch(
            favControllerProvider.select(
              (state) => state.isFavorite(listing.id!, detailState.isFavorited),
            ),
          );

    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        // SliverAppBar with collapsible header
        CommonSliverAppBar(
          expandedHeight: 250.h,
          pinned: true,
          flexibleSpace: FlexibleSpaceBar(
            background: SafeArea(
              bottom: false,
              child: ListingCarouselWidget(
                listingId: widget.listingId,
                heroImageUrl: listing.heroImageUrl,
                categoryFallbackImage: listing.categoryFallbackImage,
                media: listing.media,
                title: listing.title,
              ),
            ),
          ),
          actions: [
            if (listing.canAddToCalendar)
              _AddToCalendarAction(
                providerKey: widget.listingId,
                listing: listing,
              ),
            Semantics(
              button: true,
              label: 'share'.tr,
              child: GestureDetector(
                onTap: () {
                  trackEvent(
                    AnalyticsEvent(
                      category: 'listing',
                      action: 'listing_share_click',
                      name: listing.title ?? 'listing_${listing.id ?? ''}',
                    ),
                  );
                  final website = listing.website?.isNotEmpty == true
                      ? listing.website
                      : listing.sourceUrl;
                  shareListing(
                    title: listing.title ?? '',
                    summary: listing.summary,
                    url: website,
                    dateRange: getDateRange(listing),
                    address: listing.address,
                    context: context,
                  );
                },
                child: Container(
                  margin: EdgeInsetsDirectional.only(end: 8.w),
                  width: 38.w,
                  height: 38.w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.colorScheme.surface.withValues(alpha: 0.8),
                  ),
                  child: ExcludeSemantics(
                    child: Icon(
                      Icons.share,
                      color: theme.colorScheme.onSurface,
                      size: 22.h,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        // Main content
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 16.h),

                // Title with favourite button
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: CommonText(
                        titleText: listing.title ?? 'Untitled',
                        isHeader: true,
                        textStyle: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.visible,
                      ),
                    ),
                    if (ref
                        .watch(appThemeProvider)
                        .clientSettings
                        .favourites
                        .enable) ...[
                      SizedBox(width: 8.w),
                      Semantics(
                        label: isFavorited
                            ? 'remove_from_favourites'.tr
                            : 'add_to_favourites'.tr,
                        button: true,
                        excludeSemantics: true,
                        child: GestureDetector(
                          onTap: listing.id == null
                              ? null
                              : () => ref
                                    .read(favControllerProvider.notifier)
                                    .toggleFavourite(
                                      context,
                                      listing.id!,
                                      isFavorited,
                                    ),
                          child: Icon(
                            isFavorited
                                ? Icons.favorite
                                : Icons.favorite_border,
                            size: 22.sp,
                            color: isFavorited
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 8.h),

                // City / Cities
                ListingCityWidget(localities: listing.localities),

                // Date info
                if (listing.publishAt != null && listing.publishAt!.isNotEmpty)
                  CommonText(
                    titleText: formatDate(listing.publishAt!),
                    textStyle: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                SizedBox(height: 12.h),

                // Summary/Description
                // if (listing.summary != null && listing.summary!.isNotEmpty)
                //   CommonText(
                //     titleText: listing.summary!,
                //     textStyle: theme.textTheme.bodyMedium,
                //     overflow: TextOverflow.visible,
                //   ),
                // SizedBox(height: 16.h),

                // Full Content with HTML rendering
                if (listing.content != null && listing.content!.isNotEmpty) ...[
                  HtmlContentWidget(
                    htmlContent: listing.content ?? '',
                    showMoreText: 'showMore'.tr,
                    showLessText: 'showLess'.tr,
                  ),
                  SizedBox(height: 16.h),
                ],

                // Poll Options
                if (listing.pollOptions != null &&
                    listing.pollOptions!.isNotEmpty) ...[
                  ListingPollWidget(
                    listingId: widget.listingId,
                    pollOptions: listing.pollOptions!,
                  ),
                  SizedBox(height: 16.h),
                ],

                // Contact Information
                ContactInfoWidget(listing: listing),
                SizedBox(height: 16.h),

                // Event / Other Information
                EventInfoWidget(
                  listing: listing,
                  isEvent: listing.categorySlug?.toLowerCase() == 'events',
                ),
                SizedBox(height: 16.h),

                // Recurring event upcoming dates
                RecurringDatesWidget(listing: listing),
                SizedBox(height: 16.h),

                // Tags Section
                if (listing.tags != null && listing.tags!.isNotEmpty) ...[
                  CommonText(
                    titleText: 'tags'.tr,
                    isHeader: true,
                    textStyle: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: listing.tags!.map((tag) {
                      return Chip(
                        label: CommonText(
                          titleText: tag.name ?? '',
                          textStyle: theme.textTheme.labelSmall?.copyWith(
                            color: ref
                                .watch(appThemeProvider)
                                .colors
                                .contentColorFor(getTagColor(tag.color)),
                          ),
                        ),
                        backgroundColor: getTagColor(tag.color),
                      );
                    }).toList(),
                  ),
                  SizedBox(height: 16.h),
                ],

                // Created By
                if (listing.createdByUser != null)
                  CreatedByWidget(
                    creator: listing.createdByUser!,
                    onTap: listing.createdByUser?.id == null
                        ? null
                        : () => context.pushNamed(
                            AppRouteConstants.creatorListings.name,
                            extra: CreatorListingsScreenParams(
                              userId: listing.createdByUser!.id!,
                              displayName: listing.createdByUser!.name,
                              avatar: listing.createdByUser!.avatar,
                            ),
                          ),
                  ),
                SizedBox(height: 32.h),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// App-bar calendar icon, shown only when `listing.canAddToCalendar` is true
/// (backend flag set AND the listing actually has event date(s)).
/// Checks whether the listing's event(s) are already in the device calendar
/// on mount (passive — no permission prompt) and toggles between an "add"
/// and an "already added / remove" state.
///
/// Calendar membership lives on `listingDetailProvider` (keyed by
/// `listing.id`) rather than local state, since it's the same per-listing
/// provider the parent screen already watches — no reason for this action
/// to track a second, disconnected copy of "is this listing in the
/// calendar".
class _AddToCalendarAction extends ConsumerStatefulWidget {
  /// Same key the parent screen uses for `listingDetailProvider` (the route
  /// param — id or slug), so this action reads/writes the identical
  /// provider instance rather than a second one keyed by `listing.id`.
  final String providerKey;
  final ListingModel listing;

  const _AddToCalendarAction({
    required this.providerKey,
    required this.listing,
  });

  @override
  ConsumerState<_AddToCalendarAction> createState() =>
      _AddToCalendarActionState();
}

class _AddToCalendarActionState extends ConsumerState<_AddToCalendarAction> {
  ListingDetailNotifier get _notifier =>
      ref.read(listingDetailProvider(widget.providerKey).notifier);

  @override
  void initState() {
    super.initState();
    _notifier.refreshCalendarStatus(widget.listing);
  }

  Future<void> _onTap(bool? isInCalendar) async {
    if (isInCalendar == null) return;

    if (isInCalendar) {
      final confirmed = await CommonSheet.showConfirmation(
        context,
        title: 'remove_from_calendar'.tr,
        content: 'remove_from_calendar_confirm'.tr,
        confirmButtonText: 'ok'.tr,
        cancelButtonText: 'cancel'.tr,
      );
      if (confirmed != true) return;
      if (!mounted) return;
    }

    await _notifier.toggleCalendar(context, widget.listing);
  }

  @override
  Widget build(BuildContext context) {
    final isInCalendar = ref.watch(
      listingDetailProvider(
        widget.providerKey,
      ).select((state) => state.isInCalendar),
    );

    // Nothing to show until the first "already in calendar?" check resolves
    // — showing "add" by default and flipping to "delete" moments later
    // (once a match is found) reads as a UI glitch.
    if (isInCalendar == null) return const SizedBox.shrink();

    final theme = Theme.of(context);

    return Semantics(
      button: true,
      label: isInCalendar ? 'remove_from_calendar'.tr : 'add_to_calendar'.tr,
      child: GestureDetector(
        onTap: () => _onTap(isInCalendar),
        child: Container(
          margin: EdgeInsetsDirectional.only(end: 8.w),
          width: 38.w,
          height: 38.w,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: theme.colorScheme.surface.withValues(alpha: 0.8),
          ),
          child: ExcludeSemantics(
            child: Icon(
              isInCalendar ? Icons.event_busy : Icons.calendar_month,
              color: theme.colorScheme.onSurface,
              size: 22.h,
            ),
          ),
        ),
      ),
    );
  }
}
