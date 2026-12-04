import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/core/utils/listing_utils.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:common_components/common_components.dart';
import 'package:locale/localizations.dart';
import 'package:template_b/feat/fav/controller/fav_controller.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_item_widget.dart';

class FavScreen extends ConsumerStatefulWidget {
  final String? title;

  const FavScreen({super.key, this.title});

  @override
  ConsumerState<FavScreen> createState() => _FavScreenState();
}

class _FavScreenState extends ConsumerState<FavScreen> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(favControllerProvider.notifier).loadFavourites();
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
      ref.read(favControllerProvider.notifier).loadMore();
    }
  }

  void _handleTap(ListingModel listing) {
    openListing(context, ref, listing);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(favControllerProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: CommonAppBar(
        title: widget.title ?? 'favourites'.tr,
        showBackButton: false,
      ),
      body: _buildBody(state, theme),
    );
  }

  Widget _buildBody(state, ThemeData theme) {
    if (state.isLoading) {
      return const CommonCircularProgessIndicator();
    }

    if (state.error != null && state.items.isEmpty) {
      return Center(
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
              onPressed: () =>
                  ref.read(favControllerProvider.notifier).refresh(),
            ),
          ],
        ),
      );
    }

    if (state.items.isEmpty) {
      return Center(
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.favorite_border,
                  size: 64,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                ),
              ),
              SizedBox(height: 16.h),
              CommonText(
                titleText: 'no_favourites'.tr,
                textStyle: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(favControllerProvider.notifier).refresh(),
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == state.items.length) {
            return Padding(
              padding: EdgeInsets.symmetric(vertical: 16.h),
              child: const CommonCircularProgessIndicator(),
            );
          }
          final listing = state.items[index];
          return ListingItemWidget(
            listing: listing,
            onTap: () => _handleTap(listing),
          );
        },
      ),
    );
  }
}
