import 'dart:ui' show ImageFilter;

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:locale/localizations.dart';
import 'package:template_c/core/constant/state_constant.dart';
import 'package:template_c/core/widgets/template_c_loader.dart';
import 'package:template_c/feat/fav/data/model/response_model/get_fav_categories_response_model.dart';
import 'package:template_c/feat/home/widgets/listing/listing_item_card.dart';
import 'package:template_c/offline/fav_offline/controller/fav_offline_controller.dart';
import 'package:template_c/offline/fav_offline/presentation/offline_listing_detail_screen.dart';
import 'package:theme/theme.dart';

class FavOfflineScreen extends BaseStatefulWidget {
  const FavOfflineScreen({super.key});

  @override
  String get screenName => 'fav_offline_screen';

  @override
  ConsumerState<FavOfflineScreen> createState() => _FavOfflineScreenState();
}

class _FavOfflineScreenState extends BaseStatefulWidgetState<FavOfflineScreen> {
  bool _isDropdownOpen = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(favOfflineControllerProvider.notifier).getOfflineFavList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(favOfflineControllerProvider);
    final items = state.filteredList;
    return Scaffold(
      body: Stack(
        children: [
          Column(
            children: [
              _buildFavAppBarWidget(
                context,
                state.categories,
                state.selectedCategory,
              ),

              if (state.stateConstant == StateConstant.loading)
                const Expanded(
                  child: Center(child: TemplateCLoader(compact: true)),
                ),

              if (state.stateConstant == StateConstant.success && items.isEmpty)
                Center(
                  child: CommonText(
                    titleText: 'no_data'.tr,
                    textStyle: TextStyle(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

              if (state.stateConstant == StateConstant.success)
                Expanded(child: _buildList(context)),
            ],
          ),

          if (_isDropdownOpen && state.categories.isNotEmpty) ...[
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) => setState(() => _isDropdownOpen = false),
              ),
            ),
            Positioned(
              left: 16.w,
              top: MediaQuery.of(context).padding.top + kToolbarHeight - 8.h,
              child: _buildDropdownCard(
                state.categories,
                state.selectedCategory,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _appBarTitle(List<FavCategoryItemModel> categories, String slug) {
    final category = categories.where((c) => c.slug == slug).firstOrNull;
    return category?.title ?? 'events_dropdown'.tr;
  }

  Widget _buildFavAppBarWidget(
    BuildContext context,
    List<FavCategoryItemModel> categories,
    String selectedSlug,
  ) {
    final topPadding = MediaQuery.of(context).padding.top;
    final invertedColor = Theme.of(context).extension<AppTextColors>()!.normal;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(height: topPadding),
        SizedBox(
          height: kToolbarHeight,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 18.w),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: categories.isEmpty
                  ? null
                  : () => setState(() => _isDropdownOpen = !_isDropdownOpen),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: CommonText(
                      titleText: _appBarTitle(categories, selectedSlug),
                      textStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 24.sp,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                  if (categories.isNotEmpty) ...[
                    SizedBox(width: 8.w),
                    SvgPicture.asset(
                      'assets/icons/chevron_down.svg',
                      width: 24.w,
                      height: 24.h,
                      colorFilter: ColorFilter.mode(
                        invertedColor,
                        BlendMode.srcIn,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 1, thickness: 1),
      ],
    );
  }

  Widget _buildDropdownCard(
    List<FavCategoryItemModel> categories,
    String selectedSlug,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dividerColor =
        Theme.of(context).dividerTheme.color ?? Theme.of(context).dividerColor;
    final bgColor = isDark ? const Color(0xB20B0F13) : const Color(0x80FFFFFF);

    return ClipRRect(
      borderRadius: BorderRadius.circular(20.r),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 36, sigmaY: 36),
        child: Container(
          width: 240.w,
          padding: EdgeInsets.all(24.w),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: dividerColor, width: 1),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F000000),
                blurRadius: 52.4,
                offset: Offset(0, 8.38),
              ),
            ],
          ),
          // Organizer is intentionally absent — it is online-only.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...categories.asMap().entries.map((entry) {
                final slug = entry.value.slug ?? '';
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (entry.key > 0) SizedBox(height: 32.h),
                    _buildDropdownItem(
                      label: entry.value.title ?? '',
                      isSelected: selectedSlug == slug,
                      onTap: () {
                        setState(() => _isDropdownOpen = false);
                        ref
                            .read(favOfflineControllerProvider.notifier)
                            .updateSelectedCategory(slug);
                      },
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownItem({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final textColor = Theme.of(context).extension<AppTextColors>()!.normal;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/svg/event_icon.svg',
            width: 20.w,
            height: 20.w,
            colorFilter: ColorFilter.mode(textColor, BlendMode.srcIn),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: CommonText(
              titleText: label,
              textStyle: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 16.sp,
                height: 1.0,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          if (isSelected) SizedBox(width: 8.w),
          if (isSelected)
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildList(BuildContext context) {
    final items = ref.watch(favOfflineControllerProvider).filteredList;
    final controller = ref.watch(favOfflineControllerProvider.notifier);

    return ListView.separated(
      itemBuilder: (context, index) {
        final item = items[index];

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: ListingItemCard(
            model: item,
            onTap: () {
              final nav = Navigator.of(context);
              nav.push(
                MaterialPageRoute(
                  builder: (_) => OfflineListingDetailScreen(
                    listing: item,
                    onFavTap: item.id != null
                        ? () {
                            controller.removeFavItem(item.id!);
                            nav.pop();
                          }
                        : null,
                  ),
                ),
              );
            },
            onFavoriteTap: item.id != null
                ? () => controller.removeFavItem(item.id!)
                : null,
          ),
        );
      },
      itemCount: items.length,
      separatorBuilder: (BuildContext context, int index) {
        return 16.verticalSpace;
      },
    );
  }
}
