import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/core/utils/listing_utils.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:common_components/common_components.dart';
import 'package:locale/localizations.dart';
import 'package:template_b/routes/app_routes.dart';
import '../../data/models/listing_model.dart';
import '../../data/models/listing_filter_model.dart';
import '../../controllers/listing_provider.dart';
import '../widgets/listing_item_widget.dart';

class CreatorListingsScreenParams {
  final String userId;
  final String? displayName;
  final String? avatar;

  CreatorListingsScreenParams({
    required this.userId,
    this.displayName,
    this.avatar,
  });
}

/// Shows all listings created by a single user — opened by tapping the
/// "Created By" section on the listing detail screen.
class CreatorListingsScreen extends BaseStatefulWidget {
  final CreatorListingsScreenParams params;

  const CreatorListingsScreen({super.key, required this.params});

  @override
  String get screenName => AppRouteConstants.creatorListings.name;

  @override
  ConsumerState<CreatorListingsScreen> createState() =>
      _CreatorListingsScreenState();
}

class _CreatorListingsScreenState
    extends BaseStatefulWidgetState<CreatorListingsScreen> {
  late final ScrollController _scrollController;
  late final String _familyKey;

  @override
  void initState() {
    super.initState();
    _familyKey = 'creator_listings_${widget.params.userId}';
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(listingFilterProviderFamily(_familyKey).notifier)
          .updateFilter(
            ListingFilterModel(createdByUserId: widget.params.userId),
          );
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      final state = ref.read(listingProviderFamily(_familyKey));
      if (!state.isLoadingMore && state.hasNextPage) {
        ref.read(listingProviderFamily(_familyKey).notifier).loadNextPage();
      }
    }
  }

  void _handleListingTap(ListingModel listing) {
    openListing(context, ref, listing);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listingState = ref.watch(listingProviderFamily(_familyKey));
    final name = (widget.params.displayName?.isNotEmpty == true)
        ? widget.params.displayName!
        : 'profileScreenTitle'.tr;
    final avatar = widget.params.avatar;
    final hasAvatar = avatar != null && avatar.isNotEmpty;

    return Scaffold(
      appBar: CommonAppBar(
        title: 'profileScreenTitle'.tr,
        showBackButton: true,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                children: [
                  Container(
                    width: 56.w,
                    height: 56.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.colorScheme.primary.withValues(alpha: 0.2),
                    ),
                    child: hasAvatar
                        ? ClipOval(
                            child: CommonImage(
                              imagePath: avatar,
                              fit: BoxFit.cover,
                            ),
                          )
                        : Icon(
                            Icons.person,
                            color: theme.colorScheme.primary,
                            size: 32,
                          ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: CommonText(
                      titleText: name,
                      isHeader: true,
                      textStyle: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: CommonText(
              titleText: 'profileListings'.tr,
              isHeader: true,
              textStyle: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SizedBox(height: 8.h),
          Expanded(
            child: listingState.data == null
                ? (listingState.isLoading
                      ? const CommonCircularProgessIndicator()
                      : const SizedBox.shrink())
                : CommonRefreshableListView<ListingModel>(
                    items: listingState.items,
                    hasNextPage: listingState.hasNextPage,
                    isLoadingMore: listingState.isLoadingMore,
                    error: listingState.error,
                    emptyMessage: 'noResults'.tr,
                    errorMessage: 'errorTitle'.tr,
                    scrollController: _scrollController,
                    onRefresh: () => ref
                        .read(listingProviderFamily(_familyKey).notifier)
                        .refresh(),
                    itemBuilder: (context, listing, index) => ListingItemWidget(
                      listing: listing,
                      onTap: () => _handleListingTap(listing),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
