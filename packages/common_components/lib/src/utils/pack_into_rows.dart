/// Reorders [items] so that, laid out in a `Wrap` of [maxWidth] with [gap]
/// spacing, long chips share a row with short ones instead of each taking a
/// full line.
///
/// Every row starts with the widest remaining item, then is filled with the
/// widest items that still fit. Rows holding a single item go last so they
/// don't leave gaps between full rows.
///
/// [widthOf] must return the rendered width of each item, or packed rows may
/// not fit and fall back to normal wrapping. Returns [items] unchanged when
/// [maxWidth] is unbounded.
List<T> packIntoRows<T>({
  required List<T> items,
  required double Function(T item) widthOf,
  required double maxWidth,
  required double gap,
}) {
  if (!maxWidth.isFinite) return items;

  final remaining = [
    for (final item in items) (item: item, width: widthOf(item)),
  ]..sort((a, b) => b.width.compareTo(a.width));

  // Small margin so rounding never pushes a packed item onto the next run.
  final rowWidth = maxWidth - 1;
  final rows = <List<T>>[];
  while (remaining.isNotEmpty) {
    final first = remaining.removeAt(0);
    final row = [first.item];
    rows.add(row);
    var space = rowWidth - first.width;
    while (true) {
      final index = remaining.indexWhere((e) => e.width + gap <= space);
      if (index == -1) break;
      final next = remaining.removeAt(index);
      row.add(next.item);
      space -= next.width + gap;
    }
  }
  return [
    for (final row in rows)
      if (row.length > 1) ...row,
    for (final row in rows)
      if (row.length == 1) ...row,
  ];
}
