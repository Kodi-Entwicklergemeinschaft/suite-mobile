import 'package:flutter/material.dart';

/// A lazy-loading switcher that loads [children] accordingly.
///
/// By default renders with [IndexedStack], sizing to the tallest visited
/// child. Pass [useOffstage] to size to the active child only instead
/// (needed when this sits inside a scrollable shared across tabs, where
/// `IndexedStack`'s tallest-child sizing would leave blank scroll space
/// under shorter tabs).
///
/// Pass a new [resetKey] value (e.g. bump a counter) to force every child
/// to be torn down and rebuilt from scratch, re-running each screen's
/// `initState`.
class LazyIndexedStack extends StatefulWidget {
  const LazyIndexedStack({
    super.key,
    this.alignment = AlignmentDirectional.topStart,
    this.textDirection,
    this.sizing = StackFit.loose,
    this.index = 0,
    this.children = const [],
    this.resetKey,
    this.useOffstage = false,
  });

  final AlignmentGeometry alignment;
  final TextDirection? textDirection;
  final StackFit sizing;
  final int index;
  final List<Widget> children;

  /// Whenever this value changes (compared with `!=`), all children are
  /// invalidated: their activation state is cleared and they are rebuilt
  /// with fresh [Key]s, so `initState`/`dispose` runs again for each one.
  final Object? resetKey;

  /// When `true`, switches inactive children via [Offstage] instead of
  /// [IndexedStack] — see class doc.
  final bool useOffstage;

  @override
  LazyIndexedStackState createState() => LazyIndexedStackState();
}

class LazyIndexedStackState extends State<LazyIndexedStack> {
  late List<bool> _activated = _initializeActivatedList();

  /// Bumped every time a reset occurs; mixed into each child's [Key] so
  /// the framework treats rebuilt children as brand-new widgets.
  int _generation = 0;

  List<bool> _initializeActivatedList() =>
      List<bool>.generate(widget.children.length, (i) => i == widget.index);

  @override
  void didUpdateWidget(covariant LazyIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.children.length != widget.children.length) {
      _activated = _initializeActivatedList();
    }
    if (oldWidget.resetKey != widget.resetKey) {
      invalidateAll();
    }
  }

  /// Publicly callable: clears all activated screens and forces every
  /// currently-visible one to be rebuilt with a new identity, so their
  /// `initState` fires again on next build.
  void invalidateAll() {
    setState(() {
      _generation++;
      _activated = _initializeActivatedList();
    });
  }

  @override
  Widget build(BuildContext context) {
    _activated[widget.index] = true;

    if (widget.useOffstage) {
      final children = List.generate(_activated.length, (i) {
        if (!_activated[i]) return const SizedBox.shrink();
        return Offstage(
          offstage: i != widget.index,
          child: KeyedSubtree(
            key: ValueKey('lazy_stack_${i}_$_generation'),
            child: widget.children[i],
          ),
        );
      });
      return Stack(
        alignment: widget.alignment,
        clipBehavior: Clip.none,
        children: children,
      );
    }

    final children = List.generate(_activated.length, (i) {
      if (!_activated[i]) return const SizedBox.shrink();
      return KeyedSubtree(
        key: ValueKey('lazy_stack_${i}_$_generation'),
        child: widget.children[i],
      );
    });
    return IndexedStack(
      alignment: widget.alignment,
      sizing: widget.sizing,
      textDirection: widget.textDirection,
      index: widget.index,
      children: children,
    );
  }
}
