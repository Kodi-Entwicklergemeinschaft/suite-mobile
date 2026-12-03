import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:template_c/core/constant/state_constant.dart';
import 'package:template_c/feat/home/controller/expandable_section_controller.dart';
import 'package:template_c/feat/home/widgets/home_date_label.dart';
import 'package:template_c/feat/home/widgets/listing/listing_family_key.dart';
import 'package:template_c/feat/home/widgets/listing/listing_item_card.dart';
import 'package:template_c/feat/home/widgets/listing/listing_loading.dart';
import 'package:template_c/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_c/feat/listing/data/models/listing_model.dart';

/// A single day's row in "Sieben Tage": tappable header (title + chevron +
/// date) plus a flat, unlabeled horizontal preview of that day's events.
/// Reads the same `interestSection`/`othersSection` providers
/// [HomeEventSplitSection] uses, interest items first then others, capped at
/// [_previewCountPerSection] each.
class SevenDaysPreviewRow extends BaseStatefulWidget {
  final String dayKey;
  final DateTime dateFrom;
  final DateTime dateTo;
  final bool hasInterests;
  final String title;
  final String dateLabel;
  final VoidCallback onHeadingTap;

  /// Mirrors [_ExpandableSubSection]'s card-tap navigation.
  final void Function(ListingModel model, String familyKey) onCardTap;

  const SevenDaysPreviewRow({
    super.key,
    required this.dayKey,
    required this.dateFrom,
    required this.dateTo,
    required this.hasInterests,
    required this.title,
    required this.dateLabel,
    required this.onHeadingTap,
    required this.onCardTap,
  });

  @override
  ConsumerState<SevenDaysPreviewRow> createState() =>
      _SevenDaysPreviewRowState();

  /// Refreshes one day's interest/others providers (pull-to-refresh).
  static Future<void> refresh(WidgetRef ref, String dayKey) {
    return Future.wait([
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
    ]);
  }
}

class _SevenDaysPreviewRowState
    extends BaseStatefulWidgetState<SevenDaysPreviewRow> {
  static const int _previewCountPerSection = 5;

  ListingFilterModel get _interestFilter => ListingFilterModel(
    limit: 10,
    eventStartFrom: widget.dateFrom,
    eventStartTo: widget.dateTo,
    isInterested: null,
    interestOnly: true,
    requireLatLong: true,
  );

  ListingFilterModel get _othersFilter => ListingFilterModel(
    limit: 10,
    eventStartFrom: widget.dateFrom,
    eventStartTo: widget.dateTo,
    isInterested: null,
    interestOnly: false,
    requireLatLong: true,
  );

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      if (widget.hasInterests) _fetchInterestSection();
      ref
          .read(
            expandableSectionControllerProvider(
              ListingFamilyKey.othersSection(widget.dayKey),
            ).notifier,
          )
          .getListing(_othersFilter);
    });
  }

  @override
  void didUpdateWidget(SevenDaysPreviewRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // hasInterests can arrive after mount — fetch once it flips true.
    if (!oldWidget.hasInterests && widget.hasInterests) {
      _fetchInterestSection();
    }
  }

  void _fetchInterestSection() {
    ref
        .read(
          expandableSectionControllerProvider(
            ListingFamilyKey.interestSection(widget.dayKey),
          ).notifier,
        )
        .getListing(_interestFilter);
  }

  String get _othersFamilyKey => ListingFamilyKey.othersSection(widget.dayKey);
  String get _interestFamilyKey =>
      ListingFamilyKey.interestSection(widget.dayKey);

  @override
  Widget build(BuildContext context) {
    final othersState = ref.watch(
      expandableSectionControllerProvider(_othersFamilyKey),
    );

    if (!widget.hasInterests) {
      final items = othersState.items
          .take(10)
          .map((m) => (model: m, familyKey: _othersFamilyKey))
          .toList();
      return _buildSection(
        context,
        items: items,
        isFirstLoad:
            othersState.stateConstant == StateConstant.loading &&
            othersState.items.isEmpty,
        isEmpty:
            othersState.stateConstant == StateConstant.success && items.isEmpty,
      );
    }

    final interestState = ref.watch(
      expandableSectionControllerProvider(_interestFamilyKey),
    );

    final interestItems = interestState.items
        .take(_previewCountPerSection)
        .map((m) => (model: m, familyKey: _interestFamilyKey));
    final othersItems = othersState.items
        .take(_previewCountPerSection)
        .map((m) => (model: m, familyKey: _othersFamilyKey));
    final merged = [...interestItems, ...othersItems];

    final isFirstLoad =
        interestState.stateConstant == StateConstant.loading &&
        othersState.stateConstant == StateConstant.loading &&
        interestState.items.isEmpty &&
        othersState.items.isEmpty;

    final bothEmpty =
        interestState.stateConstant == StateConstant.success &&
        othersState.stateConstant == StateConstant.success &&
        merged.isEmpty;

    return _buildSection(
      context,
      items: merged,
      isFirstLoad: isFirstLoad,
      isEmpty: bothEmpty,
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required List<({ListingModel model, String familyKey})> items,
    required bool isFirstLoad,
    required bool isEmpty,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: GestureDetector(
            onTap: widget.onHeadingTap,
            behavior: HitTestBehavior.opaque,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: CommonText(
                          titleText: widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16.sp,
                          ),
                        ),
                      ),
                      SizedBox(width: 4.w),
                      Icon(
                        Icons.chevron_right,
                        size: 20.r,
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                HomeDateLabel(dateLabel: widget.dateLabel),
              ],
            ),
          ),
        ),
        SizedBox(height: 24.h),
        if (isFirstLoad)
          const ListingShimmerV2()
        else if (isEmpty)
          // Hide empty days entirely — no day-neutral "no events" string exists.
          const SizedBox.shrink()
        else
          _HorizontalPreview(
            items: items,
            dateFrom: widget.dateFrom,
            onCardTap: widget.onCardTap,
            onFavoriteTap: _toggleFavorite,
          ),
      ],
    );
  }

  /// Toggles favorite via the item's source section — mirrors
  /// [_ExpandableSubSection]'s `onFavoriteTap`.
  void _toggleFavorite(ListingModel model, String familyKey) {
    if (model.id == null) return;
    final notifier = ref.read(
      expandableSectionControllerProvider(familyKey).notifier,
    );
    if (model.isFavorite == true) {
      notifier.removeFav(id: model.id!);
    } else {
      notifier.addFav(id: model.id!);
    }
  }
}

class _HorizontalPreview extends StatelessWidget {
  final List<({ListingModel model, String familyKey})> items;
  final DateTime dateFrom;
  final void Function(ListingModel model, String familyKey) onCardTap;
  final void Function(ListingModel model, String familyKey) onFavoriteTap;

  const _HorizontalPreview({
    required this.items,
    required this.dateFrom,
    required this.onCardTap,
    required this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    // Same standard card + width as Today/Tomorrow (home_event_split_section.dart:283).
    const cardWidth = 296.0;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < items.length; i++) ...[
              SizedBox(
                width: cardWidth.w,
                child: ListingItemCard(
                  model: items[i].model,
                  referenceDate: dateFrom,
                  onTap: () => onCardTap(items[i].model, items[i].familyKey),
                  onFavoriteTap: () =>
                      onFavoriteTap(items[i].model, items[i].familyKey),
                ),
              ),
              if (i < items.length - 1) SizedBox(width: 12.w),
            ],
          ],
        ),
      ),
    );
  }
}
