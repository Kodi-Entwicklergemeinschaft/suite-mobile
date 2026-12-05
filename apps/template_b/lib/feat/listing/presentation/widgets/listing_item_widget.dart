import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:common_components/common_components.dart';
import 'package:locale/localizations.dart';
import 'package:theme/theme.dart';
import '../../data/models/listing_model.dart';
import '../../../../core/utils/listing_utils.dart';
import '../../../../feat/fav/controller/fav_controller.dart';

import 'package:html/parser.dart' as html_parser;

/// Reusable listing item widget - can be used in list or section
class ListingItemWidget extends ConsumerWidget {
  final ListingModel listing;
  final VoidCallback? onTap;
  final String? searchedString;

  const ListingItemWidget({
    super.key,
    required this.listing,
    this.onTap,
    this.searchedString,
  });

  bool get _isPdfHero =>
      listing.heroImageUrl?.toLowerCase().endsWith('.pdf') ?? false;

  Color _highlightColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Theme.of(
      context,
    ).colorScheme.primary.withValues(alpha: isDark ? 0.65 : 0.25);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final baseIsFav = listing.isFavorite ?? false;
    final isFav = listing.id == null
        ? baseIsFav
        : ref.watch(
            favControllerProvider.select(
              (state) => state.isFavorite(listing.id!, baseIsFav),
            ),
          );
    final localityName = listing.displayLocalityName;
    final hasLocality = localityName != null && localityName.isNotEmpty;
    final hasDate = _getDateRange() != null;
    // Locality adds a third stacked row — tighten the gaps around it so the
    // tile doesn't grow much taller than a date-only card.
    final badgeGap = hasLocality ? 4.h : 8.h;
    final semanticLabel = [
      listing.title,
      stripHtmlTags(listing.summary ?? ''),
      if (hasLocality) localityName,
      _getDateRange(),
    ].where((s) => s != null && s.isNotEmpty).join(', ');

    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: Semantics(
        button: true,
        label: semanticLabel,
        child: InkWell(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
            ref
                .read(analyticsServiceProvider)
                .logEvent(
                  AnalyticsEvent(
                    category: 'listing',
                    action: 'listing_click',
                    name: listing.title ?? 'listing_${listing.id ?? ''}',
                  ),
                );
            onTap?.call();
          },
          borderRadius: BorderRadius.circular(8.r),
          child: ExcludeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Item Image
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(color: Colors.grey, width: 0.2.w),
                  ),
                  width: 103.w,
                  height: 126.h,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8.r),
                    // A PDF hero URL can't be decoded as an image — render
                    // its first page instead of letting CommonImage fail and
                    // silently fall back to the generic category image.
                    child: _isPdfHero
                        ? PdfThumbnail(
                            url: listing.heroImageUrl,
                            width: 103.w,
                            height: 126.h,
                            fit: BoxFit.cover,
                            errorBuilder: (context) => CommonImage(
                              imagePath: listing.categoryFallbackImage ?? '',
                              width: 103.w,
                              height: 126.h,
                              fit: BoxFit.cover,
                            ),
                          )
                        : CommonImage(
                            imagePath:
                                (listing.heroImageUrl?.isNotEmpty == true)
                                ? listing.heroImageUrl!
                                : (listing.categoryFallbackImage ?? ''),
                            width: 103.w,
                            height: 126.h,
                            fit: BoxFit.cover,
                            errorWidget:
                                (listing.heroImageUrl?.isNotEmpty == true &&
                                    listing.categoryFallbackImage?.isNotEmpty ==
                                        true)
                                ? (context, error, stack) => CommonImage(
                                    imagePath: listing.categoryFallbackImage!,
                                    width: 103.w,
                                    height: 126.h,
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                  ),
                ),
                SizedBox(width: 24.w),
                // Item Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title (FIRST)
                      HighlightText(
                        source: listing.title ?? '',
                        query: searchedString,
                        highlightColor: _highlightColor(context),
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                      ),
                      SizedBox(height: badgeGap),
                      // Description (SECOND)
                      CommonText(
                        titleText: stripHtmlTags(listing.summary ?? ''),
                        textStyle: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.normal,
                        ),
                        maxLines: hasLocality ? 2 : 3,
                      ),
                      if (hasLocality || hasDate) SizedBox(height: badgeGap),
                      // Display-locality badge (THIRD) — only ever shows
                      // when the backend resolved one; never falls back to
                      // `localities`. Same styling as the date badge below.
                      if (hasLocality)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Same contrast pick as the tag chips: dark text
                              // on a pale tenant primary (e.g. a yellow brand colour).
                              Icon(
                                Icons.place_outlined,
                                size: 12.sp,
                                color: ref
                                    .watch(appThemeProvider)
                                    .colors
                                    .contentColorFor(
                                      Theme.of(context).colorScheme.primary,
                                    ),
                              ),
                              SizedBox(width: 2.w),
                              CommonText(
                                titleText: localityName,
                                textStyle: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.bold,
                                  color: ref
                                      .watch(appThemeProvider)
                                      .colors
                                      .contentColorFor(
                                        Theme.of(context).colorScheme.primary,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (hasLocality && hasDate) SizedBox(height: badgeGap),
                      // Date badge (FOURTH)
                      if (hasDate)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: CommonText(
                            titleText: _getDateRange()!,
                            textStyle: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.bold,
                              color: ref
                                  .watch(appThemeProvider)
                                  .colors
                                  .onPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (ref
                    .watch(appThemeProvider)
                    .clientSettings
                    .favourites
                    .enable) ...[
                  SizedBox(width: 8.w),
                  // Favourite button (end of row)
                  Semantics(
                    label: isFav
                        ? 'remove_from_favourites'.tr
                        : 'add_to_favourites'.tr,
                    button: true,
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: listing.id == null
                          ? null
                          : () => ref
                                .read(favControllerProvider.notifier)
                                .toggleFavourite(context, listing.id!, isFav),
                      child: Icon(
                        isFav ? Icons.favorite : Icons.favorite_border,
                        size: 22.sp,
                        color: isFav
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String stripHtmlTags(String htmlString) {
    final document = html_parser.parse(htmlString);
    return document.body?.text ?? "";
  }

  String? _getDateRange() {
    return getDateRange(listing);
  }
}
