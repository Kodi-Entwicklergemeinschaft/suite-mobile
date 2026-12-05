import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/feat/bottom_navigation/model/ui_model/bottom_nav_bar_model.dart';
import 'package:theme/theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// The docked FAB in `BottomNavigation` uses the plain `FloatingActionButton`
// constructor, whose default (non-mini, non-large) size is always 56x56
// regardless of Material 2/3, so the notch geometry below can be computed
// from this fixed constant instead of the FAB's live size.
const double _kFabDiameter = 56.0;

/// Cuts the same notch [BottomAppBar.shape]/[CircularNotchedRectangle] would,
/// but without going through `Scaffold.geometryOf()`.
///
/// `BottomAppBar`'s built-in clipper (`_BottomAppBarClipper`) reads the
/// docked FAB's live position via `Scaffold.geometryOf()`, which asserts it
/// is only read during the paint phase. Hit-testing that runs before paint —
/// e.g. the mouse tracker's per-frame device update racing a route pop
/// transition — reaches that clipper first and throws "Scaffold.geometryOf()
/// must only be accessed during the paint phase" (flutter/flutter#95877),
/// which then leaves the mouse tracker's reentrancy guard stuck, cascading
/// into repeated `_debugDuringDeviceUpdate` failures. The FAB here is always
/// `centerDocked` with a fixed diameter, so the notch can be derived locally
/// instead of asking the Scaffold for it.
class _FixedNotchClipper extends CustomClipper<Path> {
  const _FixedNotchClipper({
    required this.fabDiameter,
    required this.notchMargin,
  });

  final double fabDiameter;
  final double notchMargin;

  @override
  Path getClip(Size size) {
    final host = Rect.fromLTWH(0, 0, size.width, size.height);
    final guest = Rect.fromCenter(
      center: Offset(size.width / 2, 0),
      width: fabDiameter,
      height: fabDiameter,
    ).inflate(notchMargin);
    return const CircularNotchedRectangle().getOuterPath(host, guest);
  }

  @override
  bool shouldReclip(covariant _FixedNotchClipper oldClipper) {
    return oldClipper.fabDiameter != fabDiameter ||
        oldClipper.notchMargin != notchMargin;
  }
}

class DynamicBottomNavBar extends BaseStatelessWidget {
  final BottomNavBarModel config;
  final Function(int)? onNavItemTapped;
  final int currentIndex;

  /// When true, a notch is cut into the bar for the FAB docked above it by
  /// the parent `Scaffold` (see `BottomNavigation` — `floatingActionButton` +
  /// `floatingActionButtonLocation: centerDocked`). This widget only shapes
  /// the notch; it does not render the "+" button itself.
  final bool showAddListingNotch;

  const DynamicBottomNavBar({
    super.key,
    required this.config,
    this.onNavItemTapped,
    this.currentIndex = 0,
    this.showAddListingNotch = false,
  });

  @override
  Widget build(BuildContext context, ref) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context);

    final barColor = Brightness.light == theme.brightness
        ? Color(0xFFD0D0D0)
        : Color(0xFF636363);
    final notchMargin = 4.w;
    // iOS keeps the taller bar: the app-wide SafeArea is off for iOS
    // (main.dart), so the extra height keeps the labels clear of the home
    // indicator. Android has its inset reserved by that SafeArea instead.
    final largeText = textScale.scale(1.0) > 1.2;
    final barHeight = defaultTargetPlatform == TargetPlatform.iOS
        ? (largeText ? 120.h : 90.h)
        : (largeText ? 104.h : 80.h);
    final barChild = Container(
      height: barHeight,
      padding: EdgeInsets.only(top: 8.h, left: 24.w, right: 24.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: showAddListingNotch
            ? _buildNavTilesWithGap(config.items, context, ref, textScale)
            : _buildNavTiles(config.items, 0, context, ref, textScale),
      ),
    );

    if (!showAddListingNotch) {
      return BottomAppBar(
        notchMargin: notchMargin,
        padding: EdgeInsets.zero,
        color: barColor,
        elevation: 8,
        child: barChild,
      );
    }

    // See _FixedNotchClipper — replaces BottomAppBar(shape: ...) to avoid
    // its Scaffold.geometryOf()-based clipper crashing during hit-testing.
    return PhysicalShape(
      clipper: _FixedNotchClipper(
        fabDiameter: _kFabDiameter,
        notchMargin: notchMargin,
      ),
      elevation: 8,
      color: barColor,
      shadowColor: Colors.transparent,
      clipBehavior: Clip.none,
      // No SafeArea here: the app-wide SafeArea in main.dart (wrapping the
      // whole routed app, with maintainBottomViewPadding: true) already
      // reserves the 3-button nav inset once, below the entire Scaffold.
      // Adding another one here would double that reservation.
      child: Material(type: MaterialType.transparency, child: barChild),
    );
  }

  /// Same tiles as [_buildNavTiles], split left/right around a center gap
  /// that sits under the notch cut by [CircularNotchedRectangle] — keeps
  /// icons/labels from crowding the "+" button docked above.
  List<Widget> _buildNavTilesWithGap(
    List<NavItemModel> items,
    BuildContext context,
    WidgetRef ref,
    TextScaler textScale,
  ) {
    final leftCount = (items.length / 2).ceil();
    final leftItems = items.take(leftCount).toList();
    final rightItems = items.skip(leftCount).toList();

    return [
      ..._buildNavTiles(leftItems, 0, context, ref, textScale),
      SizedBox(width: 56.w),
      ..._buildNavTiles(rightItems, leftCount, context, ref, textScale),
    ];
  }

  List<Widget> _buildNavTiles(
    List<NavItemModel> items,
    int startIndex,
    BuildContext context,
    WidgetRef ref,
    TextScaler textScale,
  ) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final onSurface = theme.colorScheme.onSurface;
    final selectedIconColor = ref
        .watch(appThemeProvider)
        .colors
        .contentColorFor(primary);
    final unselectedColor = onSurface;
    return List.generate(items.length, (offset) {
      final index = startIndex + offset;
      final item = items[offset];
      final isSelected = currentIndex == index;
      return Expanded(
        child: Semantics(
          button: true,
          label: item.label,
          selected: isSelected,
          // Plain GestureDetector instead of InkWell: no ripple/highlight on
          // tap, the pill animation is the only selection feedback. Opaque so
          // the whole tile (not just the icon/label pixels) is tappable.
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              onNavItemTapped?.call(index);
            },
            child: ExcludeSemantics(
              // One animation value drives the pill, icon color and label
              // weight together, so they change in sync instead of the pill
              // fading while the icon/label snap.
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: isSelected ? 1.0 : 0.0),
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) {
                  final iconColor = Color.lerp(
                    unselectedColor,
                    selectedIconColor,
                    t,
                  )!;
                  final icon = Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 3.w,
                    ),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: ColorFiltered(
                        colorFilter: ColorFilter.mode(
                          iconColor,
                          BlendMode.srcIn,
                        ),
                        // The ColorFiltered above does the per-frame tint;
                        // the image itself only gets the end color so it
                        // isn't re-rendered every frame.
                        child: CommonImage(
                          imagePath: item.iconUrl,
                          width: 24.w,
                          height: 24.w,
                          fit: BoxFit.fill,
                          color: isSelected
                              ? selectedIconColor
                              : unselectedColor,
                        ),
                      ),
                    ),
                  );
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _buildPill(icon, t, primary),
                      3.verticalSpace,
                      if (item.label != null) ...[
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 2.w),
                          child: CommonText(
                            titleText: item.label!,
                            textAlign: TextAlign.center,
                            textStyle: TextStyle(
                              fontSize: 9.sp,
                              fontWeight: FontWeight.lerp(
                                FontWeight.w400,
                                FontWeight.w700,
                                t,
                              ),
                              color: onSurface,
                            ),
                            maxLines: textScale.scale(1.0) > 1.2 ? 1 : 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
    });
  }

  /// Primary pill behind [icon]; [t] is the selection animation value
  /// (0 = unselected, 1 = selected).
  Widget _buildPill(Widget icon, double t, Color color) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Pill grows out from the center while fading in.
        Positioned.fill(
          child: Transform.scale(
            scaleX: 0.6 + 0.4 * t,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color.withValues(alpha: color.a * t),
                borderRadius: BorderRadius.circular(16.r),
              ),
            ),
          ),
        ),
        icon,
      ],
    );
  }

  // Widget _buildNavBarWithFab(List<NavItemModel> items, BuildContext context) {
  //   final theme = Theme.of(context);
  //   final regularItems = items.where((item) => !item.isFab).toList();

  //   return Row(
  //     mainAxisAlignment: MainAxisAlignment.spaceEvenly,
  //     children: [
  //       // Left items
  //       ...List.generate((regularItems.length / 2).ceil(), (index) {
  //         if (index >= regularItems.length) {
  //           return SizedBox.shrink();
  //         }
  //         final item = regularItems[index];
  //         return GestureDetector(
  //           onTap: () {
  //             onNavItemTapped?.call(index);
  //           },
  //           child: Column(
  //             mainAxisAlignment: MainAxisAlignment.center,
  //             children: [
  //               Container(
  //                 width: 35.w,
  //                 height: 35.h,
  //                 decoration: BoxDecoration(
  //                   color: currentIndex == index
  //                       ? theme.colorScheme.primary
  //                       : theme.colorScheme.surfaceContainerHighest,
  //                   borderRadius: BorderRadius.circular(4.r),
  //                 ),
  //                 child: ClipRRect(
  //                   borderRadius: BorderRadius.circular(4.r),
  //                   child: CommonImage(
  //                     imagePath: item.iconUrl,
  //                     fit: BoxFit.cover,
  //                     label: 'Nav icon',
  //                   ),
  //                 ),
  //               ),
  //               if (item.label != null) ...[
  //                 Container(
  //                   constraints: BoxConstraints(maxWidth: 50.w),
  //                   child: CommonText(
  //                     titleText: item.label!,
  //                     textStyle: TextStyle(
  //                       fontSize: 12.sp,
  //                       fontWeight: FontWeight.w900,
  //                       color: currentIndex == index
  //                           ? theme.colorScheme.primary
  //                           : Colors.grey[700],
  //                     ),
  //                     maxLines: 1,
  //                     overflow: TextOverflow.ellipsis,
  //                   ),
  //                 ),
  //               ],
  //             ],
  //           ),
  //         );
  //       }),
  //       // Center spacing for FAB
  //       SizedBox(width: 50.w),
  //       // Right items
  //       ...List.generate((regularItems.length / 2).floor(), (index) {
  //         final actualIndex = (regularItems.length / 2).ceil() + index;
  //         if (actualIndex >= regularItems.length) {
  //           return SizedBox.shrink();
  //         }
  //         final item = regularItems[actualIndex];
  //         return GestureDetector(
  //           onTap: () {
  //             onNavItemTapped?.call(actualIndex);
  //           },
  //           child: Column(
  //             mainAxisAlignment: MainAxisAlignment.center,
  //             children: [
  //               Container(
  //                 width: 35.w,
  //                 height: 35.h,
  //                 decoration: BoxDecoration(
  //                   color: currentIndex == actualIndex
  //                       ? theme.colorScheme.primary
  //                       : theme.colorScheme.surfaceContainerHighest,
  //                   borderRadius: BorderRadius.circular(4.r),
  //                 ),
  //                 child: ClipRRect(
  //                   borderRadius: BorderRadius.circular(4.r),
  //                   child: CommonImage(
  //                     imagePath: item.iconUrl,
  //                     fit: BoxFit.cover,
  //                     label: 'Nav icon',
  //                   ),
  //                 ),
  //               ),
  //               if (item.label != null) ...[
  //                 Container(
  //                   constraints: BoxConstraints(maxWidth: 50.w),
  //                   child: CommonText(
  //                     titleText: item.label!,
  //                     textStyle: TextStyle(
  //                       fontSize: 12.sp,
  //                       fontWeight: FontWeight.w900,
  //                       color: currentIndex == actualIndex
  //                           ? theme.colorScheme.primary
  //                           : Colors.grey[700],
  //                     ),
  //                     maxLines: 1,
  //                     overflow: TextOverflow.ellipsis,
  //                   ),
  //                 ),
  //               ],
  //             ],
  //           ),
  //         );
  //       }),
  //     ],
  //   );
  // }
}
