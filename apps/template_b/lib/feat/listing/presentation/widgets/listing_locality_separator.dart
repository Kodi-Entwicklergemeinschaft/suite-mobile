import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:common_components/common_components.dart';
import 'package:locale/localizations.dart';
import '../../data/models/listing_model.dart';

/// Describes where (if anywhere) to inject the preferred-locality /
/// "nearby listings" separators into a rendered listing list.
class LocalitySeparatorInfo {
  /// True when the "no listings for selected locality" message should be
  /// rendered before the first item.
  final bool showEmptyPreferredMessage;

  /// Index to render the "Listings from your locality" divider before, or
  /// null when there are no preferred-locality items to introduce.
  final int? localDividerBeforeIndex;

  /// Index to render the "Listings from nearby" divider before, or null if
  /// the transition from preferred to non-preferred listings hasn't loaded
  /// yet (or there is nothing to separate).
  final int? dividerBeforeIndex;

  const LocalitySeparatorInfo({
    required this.showEmptyPreferredMessage,
    this.localDividerBeforeIndex,
    this.dividerBeforeIndex,
  });

  static const none = LocalitySeparatorInfo(showEmptyPreferredMessage: false);
}

/// Computes the separator placement for [items] given the response-level
/// `hasSeparateSections` flag. Backend guarantees `isFromPreferredLocality`
/// items are sorted before the rest, so the transition (if any) is the first
/// index where the flag isn't `true`.
LocalitySeparatorInfo computeLocalitySeparator(
  List<ListingModel> items,
  bool? hasSeparateSections,
) {
  if (hasSeparateSections != true || items.isEmpty) {
    return LocalitySeparatorInfo.none;
  }

  if (items.first.isFromPreferredLocality != true) {
    return const LocalitySeparatorInfo(
      showEmptyPreferredMessage: true,
      dividerBeforeIndex: 0,
    );
  }

  final transitionIndex = items.indexWhere(
    (e) => e.isFromPreferredLocality != true,
  );
  return LocalitySeparatorInfo(
    showEmptyPreferredMessage: false,
    localDividerBeforeIndex: 0,
    dividerBeforeIndex: transitionIndex == -1 ? null : transitionIndex,
  );
}

/// Message shown when the selected locality has no matching listings, right
/// before the "Nearby listings" divider and the rest of the (non-preferred)
/// results.
class NoPreferredLocalityMessage extends StatelessWidget {
  const NoPreferredLocalityMessage({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: SizedBox(
        // Matches the height of a ListingItemWidget row (its image is
        // 126.h) so this message occupies one listing item's worth of space.
        height: 126.h,
        width: double.infinity,
        child: Center(
          child: CommonText(
            titleText: 'noPreferredLocalityListings'.tr,
            textAlign: TextAlign.center,
            textStyle: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}

class _LocalitySeparatorDivider extends StatelessWidget {
  final String titleText;

  const _LocalitySeparatorDivider({required this.titleText});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: Row(
        children: [
          Expanded(child: Divider(color: primary)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: CommonText(
              titleText: titleText,
              textStyle: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: primary,
              ),
            ),
          ),
          Expanded(child: Divider(color: primary)),
        ],
      ),
    );
  }
}

/// Divider marking the start of the preferred-locality listings group.
class LocalListingsDivider extends StatelessWidget {
  const LocalListingsDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      _LocalitySeparatorDivider(titleText: 'localListingsLabel'.tr);
}

/// Divider marking the point where preferred-locality listings end and the
/// rest of the (non-preferred) listings begin.
class NearbyListingsDivider extends StatelessWidget {
  const NearbyListingsDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      _LocalitySeparatorDivider(titleText: 'nearbyListingsLabel'.tr);
}

/// Wraps [itemWidget] with the empty-preferred-locality message and/or the
/// "Listings from your locality" / "Listings from nearby" dividers when
/// [separatorInfo] calls for either at [index].
Widget buildListingRowWithLocalitySeparator({
  required LocalitySeparatorInfo separatorInfo,
  required int index,
  required Widget itemWidget,
}) {
  final showMessage = index == 0 && separatorInfo.showEmptyPreferredMessage;
  final showLocalDivider = separatorInfo.localDividerBeforeIndex == index;
  final showNearbyDivider = separatorInfo.dividerBeforeIndex == index;

  if (!showMessage && !showLocalDivider && !showNearbyDivider) {
    return itemWidget;
  }

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (showLocalDivider) const LocalListingsDivider(),
      if (showMessage) const NoPreferredLocalityMessage(),
      if (showNearbyDivider) const NearbyListingsDivider(),
      itemWidget,
    ],
  );
}
