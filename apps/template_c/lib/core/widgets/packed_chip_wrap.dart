import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:template_c/core/widgets/template_chip.dart';

/// A [Wrap] of [TemplateChip]s reordered so long labels share a row with
/// short ones instead of each taking a full line.
///
/// [chipBuilder] must build its chip with the same [metrics], and with a
/// prefix icon of the size returned by [iconSizeOf], or packed rows may not
/// fit and fall back to normal wrapping.
class PackedChipWrap<T> extends StatelessWidget {
  const PackedChipWrap({
    super.key,
    required this.items,
    required this.labelOf,
    required this.chipBuilder,
    this.iconSizeOf,
    this.metrics = TemplateChipMetrics.compact,
    this.spacing = 8,
    this.runSpacing = 12,
  });

  final List<T> items;
  final String Function(T item) labelOf;

  /// Width of the item's prefix icon, or null when it has none.
  final double? Function(T item)? iconSizeOf;
  final Widget Function(BuildContext context, T item) chipBuilder;
  final TemplateChipMetrics metrics;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: spacing.w,
        runSpacing: runSpacing.h,
        children: _packIntoRows(
          context,
          constraints.maxWidth,
        ).map((item) => chipBuilder(context, item)).toList(),
      ),
    );
  }

  List<T> _packIntoRows(BuildContext context, double maxWidth) => packIntoRows(
    items: items,
    widthOf: (item) => TemplateChip.measureWidth(
      context,
      label: labelOf(item),
      prefixIconSize: iconSizeOf?.call(item),
      metrics: metrics,
    ),
    maxWidth: maxWidth,
    gap: spacing.w,
  );
}
