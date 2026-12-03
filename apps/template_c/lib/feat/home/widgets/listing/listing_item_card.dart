import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:locale/localizations.dart';
import 'package:template_c/core/utils/template_c_colors.dart';
import 'package:template_c/core/widgets/address_text.dart';
import 'package:template_c/core/widgets/date_badge.dart';
import 'package:template_c/core/widgets/favorite_button.dart';
import 'package:template_c/core/utils/listing_utils.dart';
import 'package:template_c/feat/home/widgets/listing/listing_card_shells.dart';
import 'package:template_c/feat/home/widgets/listing/listing_more_links.dart';
import 'package:template_c/feat/listing/controller/listing_controller.dart';
import 'package:template_c/feat/listing/data/models/listing_model.dart';
import 'package:template_c/feat/listing/ui/widgets/listing_image_carousel.dart';
import 'package:template_c/offline/fav_offline/controller/fav_offline_controller.dart';

enum ListingCardVariant { standard, subcategory, moreDates, highlight, compact }

class ListingItemCard extends BaseStatelessWidget {
  final ListingModel model;
  final String familyKey;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;

  /// The day currently being viewed/queried (e.g. "today", "tomorrow", or a
  /// specific day-tab date) — used to advance the date badge across a
  /// multi-day event's span. Defaults to [DateTime.now] for callers with no
  /// day-specific screen context (search, favorites, generic feeds).
  final DateTime? referenceDate;
  final ListingCardVariant _variant;

  const ListingItemCard({
    super.key,
    required this.model,
    this.familyKey = '',
    this.onTap,
    this.onFavoriteTap,
    this.referenceDate,
  }) : _variant = ListingCardVariant.standard;

  const ListingItemCard.highlight({
    super.key,
    required this.model,
    this.familyKey = '',
    this.onTap,
  }) : onFavoriteTap = null,
       referenceDate = null,
       _variant = ListingCardVariant.highlight;

  const ListingItemCard.subcategory({
    super.key,
    required this.model,
    this.onTap,
  }) : familyKey = '',
       onFavoriteTap = null,
       referenceDate = null,
       _variant = ListingCardVariant.subcategory;

  const ListingItemCard.moreDates({super.key, required this.model, this.onTap})
    : familyKey = '',
      onFavoriteTap = null,
      referenceDate = null,
      _variant = ListingCardVariant.moreDates;

  const ListingItemCard.compact({super.key, required this.model, this.onTap})
    : familyKey = '',
      onFavoriteTap = null,
      referenceDate = null,
      _variant = ListingCardVariant.compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = familyKey.isNotEmpty
        ? ref.read(listingControllerProvider(familyKey).notifier)
        : null;

    void onFavTap() {
      if (onFavoriteTap != null) {
        onFavoriteTap!();
        return;
      }
      if (controller == null || model.id == null) return;
      if (model.isFavorite == true) {
        controller.removeFav(id: model.id!);
        ref
            .read(favOfflineControllerProvider.notifier)
            .removeFavItem(model.id!);
      } else {
        controller.addFav(id: model.id!);
        final res = model.copyWith(isFavorite: true);
        ref.read(favOfflineControllerProvider.notifier).addFavItem(res);
      }
    }

    void onMoreTap(String key) => openListingMore(context, ref, model, key);

    // No tap feedback on cards the backend marks as not tappable.
    final cardTap = model.isCardTappable ? onTap : null;

    if (_variant == ListingCardVariant.subcategory) {
      return _CompactCard(model: model, onTap: cardTap, onMoreTap: onMoreTap);
    }
    if (_variant == ListingCardVariant.moreDates) {
      return _CompactVerticalCard(model: model, onTap: cardTap);
    }
    if (_variant == ListingCardVariant.highlight) {
      return _HighlightCard(model: model, onTap: cardTap, onFavTap: onFavTap);
    }
    if (_variant == ListingCardVariant.compact) {
      return _SearchCard(model: model, onTap: cardTap, onMoreTap: onMoreTap);
    }

    final badgeDate = resolvedBadgeDate(
      model,
      referenceDate: referenceDate ?? DateTime.now(),
    );
    final imageUrls = model.resolvedImageUrl != null
        ? [model.resolvedImageUrl!]
        : <String>[];

    return StandardCardShell(
      onTap: cardTap,
      imageWidget: ListingImageCarousel(
        imageUrls: imageUrls,
        categoryFallbackImage: model.imageFallback,
        day: badgeDate?.day.toString() ?? '',
        month: badgeDate != null ? monthAbbr(badgeDate.month) : '',
        isFavorite: model.isFavorite ?? false,
        height: 272,
        borderRadius: 8,
        badgeBorderRadius: 4,
        onFavoriteTap: onFavTap,
        showGradientOverlay: false,
      ),
      infoSection: _CardInfoSection(model: model, onMoreTap: onMoreTap),
    );
  }
}

// ============================================================================
// COMPACT CARD — same design as the old SubcategoryCard
// ============================================================================

class _CompactCard extends StatelessWidget {
  final ListingModel model;
  final VoidCallback? onTap;
  final void Function(String key)? onMoreTap;

  const _CompactCard({required this.model, this.onTap, this.onMoreTap});

  @override
  Widget build(BuildContext context) {
    final title = model.title ?? '';
    final dateRange = getDateRange(model) ?? '';
    final timeText = formatEventTime(model.eventStart, model.eventEnd);
    final actionLabel = model.displayAddress ?? '';
    final subcategoryTitle = model.subcategoryTitle ?? '';
    final sourceLabel = model.metadataInfo?.sourceLabel;

    // Construction sites / citizen participation: a subcategory line and
    // secondary links replace the date, time and address lines.
    final moreLinks = model.moreActions;
    final hasMore = moreLinks.isNotEmpty && onMoreTap != null;

    final iconTint = ColorFilter.mode(
      Theme.of(context).textTheme.bodyMedium?.color ?? Colors.black,
      BlendMode.srcIn,
    );
    return CompactCardShell(
      onTap: onTap,
      imageWidget: model.resolvedImageUrl != null
          ? buildListingImage(model, width: 96.w, height: 96.h)
          : Container(color: Theme.of(context).colorScheme.surfaceContainer),
      contentColumn: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: hasMore
            ? MainAxisAlignment.spaceBetween
            : MainAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              CardTitleText(title),
              SizedBox(height: 4.h),
              if (hasMore) ...[
                if (subcategoryTitle.isNotEmpty)
                  CardSubtitleText(subcategoryTitle, maxLines: 1),
              ] else ...[
                if (dateRange.isNotEmpty) ...[
                  CardSubtitleText(dateRange, maxLines: 1),
                ],
                if (timeText.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  CardSubtitleText(timeText, maxLines: 1),
                ],
              ],
              // Credited data source, e.g. "Quelle: WVV Baustellenatlas" on
              // construction sites. One line; drops trailing words
              // ("Quelle: WVV") when it doesn't fit.
              if (sourceLabel != null) ...[
                SizedBox(height: 2.h),
                CardSourceText(
                  prefix: 'listing_source_prefix'.tr,
                  label: sourceLabel,
                ),
              ],
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (hasMore)
                Flexible(
                  child: ListingMoreLinks(links: moreLinks, onTap: onMoreTap!),
                )
              else if (actionLabel.isNotEmpty)
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/map_pin_icon.svg',
                        width: 12.w,
                        height: 12.h,
                        colorFilter: iconTint,
                      ),
                      SizedBox(width: 4.w),
                      Flexible(
                        child: AddressText(
                          meta: model.metadataInfo?.address,
                          fallback: actionLabel,
                          maxLines: 1,
                          letterSpacing: 0.26,
                        ),
                      ),
                    ],
                  ),
                ),
              _EndDatePill(eventEnd: model.eventEnd),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Until 12.05.26" pill shown bottom-right on cards that carry secondary
/// links (construction sites, participation). Hidden without an end date.
class _EndDatePill extends StatelessWidget {
  final DateTime? eventEnd;

  const _EndDatePill({required this.eventEnd});

  @override
  Widget build(BuildContext context) {
    final label = formatBisDate(eventEnd);
    if (label.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.4.w, vertical: 3.1.h),
      decoration: BoxDecoration(
        color: Theme.of(context).dividerTheme.color?.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(21.r),
      ),
      child: CommonText(
        titleText: label,
        textStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.sp),
      ),
    );
  }
}

// ============================================================================
// COMPACT VERTICAL CARD — date, time, price pill (no title, no venue)
// ============================================================================

class _CompactVerticalCard extends StatelessWidget {
  final ListingModel model;
  final VoidCallback? onTap;

  const _CompactVerticalCard({required this.model, this.onTap});

  @override
  Widget build(BuildContext context) {
    final dateLine = getDateRange(model) ?? '';
    final timeLine = formatEventTime(model.eventStart, model.eventEnd);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(8.w),
        decoration: BoxDecoration(
          color: context.templateColors.surfaceBg,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: Theme.of(context).dividerTheme.color!,
            width: 1.w,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0x14000000),
              offset: Offset(0, 8.h),
              blurRadius: 54.r,
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Square image
              ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: SizedBox(
                  width: 96.w,
                  height: 96.h,
                  child: model.resolvedImageUrl != null
                      ? buildListingImage(model, width: 96.w, height: 96.h)
                      : Container(
                          color: Theme.of(context).colorScheme.surfaceContainer,
                        ),
                ),
              ),
              SizedBox(width: 12.w),
              // Right column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Date + time
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CommonText(
                          titleText: dateLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textStyle: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14.sp,
                            letterSpacing: 0.28,
                          ),
                        ),
                        if (timeLine.isNotEmpty) ...[
                          SizedBox(height: 4.h),
                          CommonText(
                            titleText: timeLine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textStyle: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 14.sp,
                              letterSpacing: 0.28,
                              color: TemplateCColors.subHeadingGrey,
                            ),
                          ),
                        ],
                      ],
                    ),
                    _PriceWidget(model: model),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// SHARED PRICE WIDGET
// ============================================================================

class _PriceWidget extends StatelessWidget {
  final ListingModel model;

  const _PriceWidget({required this.model});

  @override
  Widget build(BuildContext context) {
    // if (model.isFreeEntry == true) {
    //   return CommonText(
    //     titleText: 'listing_detail_facts_free'.tr,
    //     textStyle: TextStyle(
    //       fontWeight: FontWeight.w700,
    //       fontSize: 13.sp,
    //       color: Theme.of(context).colorScheme.primary,
    //     ),
    //   );
    // }
    if (model.priceTag != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            'assets/svg/price_tag.svg',
            width: 13.w,
            height: 13.h,
            colorFilter: ColorFilter.mode(
              Theme.of(context).colorScheme.primary,
              BlendMode.srcIn,
            ),
          ),
          SizedBox(width: 3.w),
          CommonText(
            titleText: '${model.priceTag} €',
            textStyle: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.sp,
              letterSpacing: 0.28,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }
}

// ============================================================================
// STANDARD CARD INFO SECTION
// ============================================================================

class _CardInfoSection extends StatelessWidget {
  final ListingModel model;
  final void Function(String key)? onMoreTap;

  const _CardInfoSection({required this.model, this.onMoreTap});

  @override
  Widget build(BuildContext context) {
    // Construction sites / citizen participation: secondary links sit opposite
    // the title.
    final moreLinks = model.moreActions;
    final hasMore = moreLinks.isNotEmpty && onMoreTap != null;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: CommonText(
                  titleText: model.title ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 17.sp,
                    letterSpacing: 0.34,
                    color: context.isDarkMode
                        ? TemplateCColors.textAndIconWhite
                        : TemplateCColors.textDark,
                  ),
                ),
              ),
              if (hasMore) ...[
                SizedBox(width: 10.w),
                ListingMoreLinks(links: moreLinks, onTap: onMoreTap!),
              ],
              SizedBox(width: 10.w),
              _PriceWidget(model: model),
            ],
          ),
          if (getDateRange(model) != null) ...[
            SizedBox(height: 6.h),
            CommonText(
              titleText: getDateRange(model)!,
              textStyle: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14.sp,
                letterSpacing: 0.28,
                color: TemplateCColors.subHeadingGrey,
              ),
            ),
          ],
          if (formatEventTime(model.eventStart, model.eventEnd).isNotEmpty) ...[
            SizedBox(height: 2.h),
            CommonText(
              titleText: formatEventTime(model.eventStart, model.eventEnd),
              textStyle: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 13.sp,
                letterSpacing: 0.26,
                color: TemplateCColors.subHeadingGrey,
              ),
            ),
          ],
          // Credited data source on construction sites ("Quelle: WVV
          // Baustellenatlas"); one line, same as the home slider card.
          if (model.metadataInfo?.sourceLabel case final sourceLabel?) ...[
            SizedBox(height: 2.h),
            CardSourceText(
              prefix: 'listing_source_prefix'.tr,
              label: sourceLabel,
            ),
          ],
          SizedBox(height: 12.h),
          if (model.displayAddress?.isNotEmpty == true)
            AddressText(
              meta: model.metadataInfo?.address,
              fallback: model.displayAddress ?? '',
              maxLines: 1,
              letterSpacing: 0.28,
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// SEARCH CARD — image left, title + price right, date in primary, venue·address
// ============================================================================

class _SearchCard extends StatelessWidget {
  final ListingModel model;
  final VoidCallback? onTap;
  final void Function(String key)? onMoreTap;

  const _SearchCard({required this.model, this.onTap, this.onMoreTap});

  @override
  Widget build(BuildContext context) {
    final title = model.title ?? '';

    // Construction sites / citizen participation: a subcategory line and
    // secondary links replace the date, time and address lines.
    final moreLinks = model.moreActions;
    final hasMore = moreLinks.isNotEmpty && onMoreTap != null;

    final dateText = hasMore
        ? (model.subcategoryTitle ?? '')
        : (getDateRange(model) ?? '');
    final timeText = hasMore
        ? ''
        : formatEventTime(model.eventStart, model.eventEnd);

    final locationText = model.displayAddress ?? '';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 112.h),
        padding: EdgeInsets.all(8.w),
        decoration: BoxDecoration(
          color: context.templateColors.surfaceBg,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: Theme.of(context).dividerTheme.color!,
            width: 1.w,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0x14000000),
              offset: Offset(0, 8.h),
              blurRadius: 54.r,
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Square image
              ClipRRect(
                borderRadius: BorderRadius.circular(10.r),
                child: SizedBox(
                  width: 96.w,
                  height: 96.w,
                  child: model.resolvedImageUrl != null
                      ? buildListingImage(model, width: 96.w, height: 96.w)
                      : Container(
                          color: Theme.of(context).colorScheme.surfaceContainer,
                        ),
                ),
              ),
              SizedBox(width: 12.w),
              // Right column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Title row + price
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: CommonText(
                                titleText: title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textStyle: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16.sp,
                                  letterSpacing: 0.3,
                                  color: context.isDarkMode
                                      ? TemplateCColors.textAndIconWhite
                                      : TemplateCColors.textDark,
                                ),
                              ),
                            ),
                            SizedBox(width: 6.w),
                            _PriceWidget(model: model),
                          ],
                        ),
                        SizedBox(height: 4.h),
                        // Date range — primary color
                        if (dateText.isNotEmpty)
                          CommonText(
                            titleText: dateText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textStyle: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 14.sp,
                              letterSpacing: 0.26,
                              color: TemplateCColors.subHeadingGrey,
                            ),
                          ),
                        // Time — below date
                        if (timeText.isNotEmpty) ...[
                          SizedBox(height: 2.h),
                          CommonText(
                            titleText: timeText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textStyle: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 14.sp,
                              letterSpacing: 0.26,
                              color: TemplateCColors.subHeadingGrey,
                            ),
                          ),
                        ],
                        // Credited data source on construction sites, under
                        // "Baustellen"; one line, same as the home slider.
                        if (model.metadataInfo?.sourceLabel
                            case final sourceLabel?) ...[
                          SizedBox(height: 2.h),
                          CardSourceText(
                            prefix: 'listing_source_prefix'.tr,
                            label: sourceLabel,
                          ),
                        ],
                      ],
                    ),
                    // Venue · Address — pinned to the bottom of the card
                    if (hasMore)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: ListingMoreLinks(
                              links: moreLinks,
                              onTap: onMoreTap!,
                            ),
                          ),
                          _EndDatePill(eventEnd: model.eventEnd),
                        ],
                      )
                    else if (locationText.isNotEmpty)
                      AddressText(
                        meta: model.metadataInfo?.address,
                        fallback: locationText,
                        maxLines: 1,
                        letterSpacing: 0.26,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// HIGHLIGHT CARD
// ============================================================================

class _HighlightCard extends StatelessWidget {
  final ListingModel model;
  final VoidCallback? onTap;
  final VoidCallback? onFavTap;

  const _HighlightCard({required this.model, this.onTap, this.onFavTap});

  @override
  Widget build(BuildContext context) {
    final badgeDate = resolvedBadgeDate(model, referenceDate: DateTime.now());
    final date = badgeDate?.day.toString() ?? '';
    final month = badgeDate != null ? monthAbbr(badgeDate.month) : '';

    // One tap target for the whole tile: the chip/title/category column sits
    // above the image in the Stack and would otherwise swallow taps. The
    // favourite button keeps its own tap (innermost gesture wins).
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 296.w,
        height: 400.h,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: Theme.of(context).dividerTheme.color!,
            width: 1.w,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0x14000000),
              offset: Offset(0, 8.h),
              blurRadius: 54.r,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20.r),
          child: Stack(
            children: [
              Positioned.fill(child: buildListingImage(model)),
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0x330B0F13), Color(0xFF0B0F13)],
                        stops: [0.0, 0.8238],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ),
              ),
              // Positioned.fill(
              //   child: IgnorePointer(
              //     child: Container(color: const Color(0xFF0B0F13)),
              //   ),
              // ),
              Positioned(
                top: 12.h,
                left: 12.w,
                child: DateBadge(date: date, month: month),
              ),

              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          borderRadius: BorderRadius.circular(100.r),
                        ),
                        child: CommonText(
                          titleText: 'highlight_chip_label'.tr,
                          textStyle: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: TemplateCColors.lightModeBackground,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      12.verticalSpace,
                      CommonText(
                        maxLines: 2,
                        titleText: (model.title ?? '').toUpperCase(),
                        textAlign: TextAlign.center,
                        textStyle: context
                            .templateColors
                            .secondaryTextTheme
                            ?.bodyMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w400,
                              fontSize: 30.sp,
                              height: 1,
                              color: TemplateCColors.lightModeBackground,
                              letterSpacing: 0.02,
                            ),
                      ),
                      8.verticalSpace,
                      if ((model.subcategoryTitle ?? '').isNotEmpty)
                        CommonText(
                          titleText: model.subcategoryTitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          textStyle: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: TemplateCColors.lightModeBackground,
                            fontSize: 14.sp,
                            letterSpacing: 0.02,
                            height: 1,
                          ),
                        ),
                      36.verticalSpace,
                    ],
                  ),
                ),
              ),

              Positioned(
                top: 12.h,
                right: 12.w,
                child: FavoriteButton(
                  isFavorite: model.isFavorite ?? false,
                  onTap: onFavTap,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
