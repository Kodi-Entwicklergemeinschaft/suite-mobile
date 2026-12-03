import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:locale/localizations.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_c/core/constant/common_enums.dart';
import 'package:template_c/core/constant/state_constant.dart';
import 'package:template_c/core/constant/storage_keys.dart';
import 'package:template_c/core/widgets/template_c_loader.dart';
import 'package:template_c/core/utils/listing_utils.dart';
import 'package:template_c/feat/home/controller/expandable_section_controller.dart';
import 'package:template_c/feat/home/controller/home_controller.dart';
import 'package:template_c/feat/home/widgets/banner_widget.dart';
import 'package:template_c/feat/home/widgets/home_date_label.dart';
import 'package:template_c/feat/home/widgets/listing/listing_family_key.dart';
import 'package:template_c/feat/home/widgets/listing/listing_item_card.dart';
import 'package:template_c/feat/home/widgets/listing/listing_loading.dart';
import 'package:template_c/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_c/feat/listing/data/models/listing_model.dart';

/// Renders a home-screen day's events as two stacked, full-width vertical
/// blocks — "from your interests" and "more events" — each with its own
/// "See All" that expands the block in place with pagination (mockup
/// option 3), collapsing again on pull-to-refresh.
///
/// When [hasInterests] is false, renders a single unsplit block instead.
/// Used by [HomeSingleDayView] for Today/Tomorrow/rolling day-tabs/Custom
/// Calendar — every day-tab screen shares this same shape.
class HomeEventSplitSection extends ConsumerWidget {
  final String dayKey;
  final DateTime dateFrom;
  final DateTime dateTo;
  final bool hasInterests;

  final String interestTitle;
  final String othersTitle;

  /// Title used when [hasInterests] is false (single unsplit section).
  final String unsplitTitle;

  /// Formatted date (e.g. "Mo, 19 Jan 26") shown right-aligned next to each
  /// section's title (interest and others alike) — matches the date that
  /// used to appear on the single pre-split `ListingWidget` header.
  final String dateLabel;

  /// Whether the guest-only banner may render between the two sections.
  final bool showBanner;

  const HomeEventSplitSection({
    super.key,
    required this.dayKey,
    required this.dateFrom,
    required this.dateTo,
    required this.hasInterests,
    required this.interestTitle,
    required this.othersTitle,
    required this.unsplitTitle,
    required this.dateLabel,
    this.showBanner = true,
  });

  /// Guest-only banner shown between the two sections, gated by [showBanner].
  bool _isBannerVisible(WidgetRef ref) {
    if (!showBanner) return false;
    final pref = ref.watch(preferenceManagerProvider);
    final isGuest =
        pref.getStringOrEmpty(StorageKeys.authRole) == UserRole.guest.value;
    return isGuest && !ref.watch(homeControllerProvider).isConfigLoading;
  }

  ListingFilterModel get _othersFilter => ListingFilterModel(
    limit: 10,
    eventStartFrom: dateFrom,
    eventStartTo: dateTo,
    isInterested: null,
    interestOnly: false,
    requireLatLong: true,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!hasInterests) {
      return _ExpandableSubSection(
        familyKey: ListingFamilyKey.othersSection(dayKey),
        title: unsplitTitle,
        dateLabel: dateLabel,
        filter: _othersFilter,
        emptyMessageKey: 'home_no_events_today',
        referenceDate: dateFrom,
      );
    }

    final interestState = ref.watch(
      expandableSectionControllerProvider(
        ListingFamilyKey.interestSection(dayKey),
      ),
    );
    final othersState = ref.watch(
      expandableSectionControllerProvider(
        ListingFamilyKey.othersSection(dayKey),
      ),
    );
    final interestConfirmedEmpty =
        interestState.stateConstant == StateConstant.success &&
        interestState.items.isEmpty;
    final othersConfirmedEmpty =
        othersState.stateConstant == StateConstant.success &&
        othersState.items.isEmpty;

    if (interestConfirmedEmpty && othersConfirmedEmpty) {
      return _EmptyMessage(messageKey: 'home_no_events_today');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ExpandableSubSection(
          familyKey: ListingFamilyKey.interestSection(dayKey),
          title: interestTitle,
          dateLabel: dateLabel,
          filter: ListingFilterModel(
            limit: 10,
            eventStartFrom: dateFrom,
            eventStartTo: dateTo,
            isInterested: null,
            interestOnly: true,
            requireLatLong: true,
          ),
          emptyMessageKey: 'home_no_interest_events_today',
          referenceDate: dateFrom,
        ),
        // "Others" empty while interests has data — hide the whole block
        // instead of showing its own empty message (only shown when both
        // sections are empty, handled above).
        if (!othersConfirmedEmpty) ...[
          if (_isBannerVisible(ref))
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: HeadlineBannerWidget(onActionTap: () {}),
            )
          else
            SizedBox(height: 32.h),
          _ExpandableSubSection(
            familyKey: ListingFamilyKey.othersSection(dayKey),
            title: othersTitle,
            dateLabel: dateLabel,
            filter: _othersFilter,
            emptyMessageKey: 'home_no_events_today',
            referenceDate: dateFrom,
          ),
        ],
      ],
    );
  }
}

class _ExpandableSubSection extends BaseStatefulWidget {
  final String familyKey;
  final String title;
  final ListingFilterModel filter;
  final String emptyMessageKey;

  /// Formatted date shown right-aligned next to [title]. Optional so other
  /// callers of this private widget can omit it if needed.
  final String? dateLabel;

  /// The day this section is showing (today/tomorrow/a specific day-tab
  /// date) — forwarded to each [ListingItemCard] so multi-day events'
  /// badges track this day instead of staying pinned to eventStart.
  final DateTime? referenceDate;

  const _ExpandableSubSection({
    required this.familyKey,
    required this.title,
    required this.filter,
    required this.emptyMessageKey,
    this.dateLabel,
    this.referenceDate,
  });

  @override
  ConsumerState<_ExpandableSubSection> createState() =>
      _ExpandableSubSectionState();
}

class _ExpandableSubSectionState
    extends BaseStatefulWidgetState<_ExpandableSubSection> {
  static const int _previewCount = 5;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref
          .read(expandableSectionControllerProvider(widget.familyKey).notifier)
          .getListing(widget.filter);
    });
  }

  void _onCardTap(BuildContext context, ListingModel model) {
    openListingDetail(
      context,
      ref,
      model,
      familyKey: widget.familyKey,
      referenceDate: widget.referenceDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(
      expandableSectionControllerProvider(widget.familyKey),
    );
    final notifier = ref.read(
      expandableSectionControllerProvider(widget.familyKey).notifier,
    );

    final isFirstLoad =
        state.stateConstant == StateConstant.loading && state.items.isEmpty;
    final isEmptyResult =
        state.stateConstant == StateConstant.success && state.items.isEmpty;

    if (isFirstLoad) return const ListingShimmerV2();
    if (isEmptyResult) {
      return _EmptyMessage(messageKey: widget.emptyMessageKey);
    }
    if (state.stateConstant == StateConstant.error && state.items.isEmpty) {
      return const ListingStatusWidget(isError: true);
    }

    final displayItems = state.isExpanded
        ? state.items
        : state.items.take(_previewCount).toList();
    final showSeeAll =
        !state.isExpanded &&
        (state.items.length > _previewCount || state.hasMore);
    final showLoadMore =
        state.isExpanded && state.hasMore && !state.isLoadingMore;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: CommonText(
                  titleText: widget.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16.sp,
                    height: 1.2,
                  ),
                ),
              ),
              if (widget.dateLabel != null) ...[
                4.horizontalSpace,
                HomeDateLabel(dateLabel: widget.dateLabel!),
              ],
            ],
          ),
        ),
        SizedBox(height: 24.h),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          itemCount: displayItems.length,
          separatorBuilder: (_, __) => SizedBox(height: 24.h),
          itemBuilder: (context, index) {
            final model = displayItems[index];
            return ListingItemCard(
              model: model,
              onTap: () => _onCardTap(context, model),
              referenceDate: widget.referenceDate,
              onFavoriteTap: () {
                if (model.id == null) return;
                if (model.isFavorite == true) {
                  notifier.removeFav(id: model.id!);
                } else {
                  notifier.addFav(id: model.id!);
                }
              },
            );
          },
        ),
        if (showSeeAll) ...[
          SizedBox(height: 16.h),
          _SeeAllButton(onTap: notifier.expand),
        ],
        if (state.isLoadingMore) ...[
          SizedBox(height: 16.h),
          const Center(child: TemplateCLoader(compact: true)),
        ],
        if (showLoadMore) ...[
          SizedBox(height: 16.h),
          _SeeAllButton(onTap: notifier.loadMore, labelKey: 'home_show_more'),
        ],
      ],
    );
  }
}

class _SeeAllButton extends StatelessWidget {
  final VoidCallback onTap;
  final String labelKey;

  const _SeeAllButton({required this.onTap, this.labelKey = 'home_see_all'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 24.w),
          child: CommonText(
            titleText: labelKey.tr,
            textStyle: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14.sp,
              decoration: TextDecoration.underline,
              decorationStyle: TextDecorationStyle.solid,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  final String messageKey;

  const _EmptyMessage({required this.messageKey});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 32.h),
        child: CommonText(
          titleText: messageKey.tr,
          textAlign: TextAlign.center,
          textStyle: TextStyle(
            fontSize: 14.sp,
            color: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}
