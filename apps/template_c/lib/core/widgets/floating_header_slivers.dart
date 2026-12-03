import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Resting-state gap above/below a floating chip/tab bar.
const double kFloatingHeaderRestingSpacing = 24;

/// Vertical padding baked into a floating chip/tab bar's own [Container],
/// which is all that remains once it floats back in mid-scroll (the resting
/// spacers scroll away with content).
const double kFloatingHeaderPadding = 10;

/// Returns `[topSpacer, floatingHeader, bottomSpacer]` for a chip/tab bar
/// that scrolls away with content and floats back in on scroll-up.
///
/// [childHeight] is the child's own raw content height (e.g. chip height),
/// excluding its [kFloatingHeaderPadding]. Resting spacing is fixed at
/// [kFloatingHeaderRestingSpacing]; the spacers only occupy the difference
/// between that and [kFloatingHeaderPadding], since the header itself
/// already carries [kFloatingHeaderPadding] and re-floats with it mid-scroll.
List<Widget> floatingHeaderSlivers({
  required Widget child,
  required double childHeight,
}) {
  final spacing = (kFloatingHeaderRestingSpacing - kFloatingHeaderPadding).h;
  final extent = (childHeight + kFloatingHeaderPadding * 2).h;
  return [
    SliverToBoxAdapter(child: SizedBox(height: spacing)),
    SliverPersistentHeader(
      floating: true,
      delegate: _FixedExtentHeaderDelegate(child: child, extent: extent),
    ),
    SliverToBoxAdapter(child: SizedBox(height: spacing)),
  ];
}

class _FixedExtentHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double extent;

  _FixedExtentHeaderDelegate({required this.child, required this.extent});

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _FixedExtentHeaderDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.extent != extent;
  }
}
