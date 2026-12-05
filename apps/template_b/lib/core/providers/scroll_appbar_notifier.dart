import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reusable notifier for the "has the user scrolled past the top" boolean
/// that drives AppBar background/elevation on scrollable filter-style
/// screens. Each screen declares its own top-level `NotifierProvider`
/// instance of this class (see `listing_filters_screen.dart`,
/// `locality_filter_screen.dart`) — state is isolated per provider
/// declaration, not per class, so reuse here doesn't leak between screens.
class ScrollAppBarNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void update(bool scrolled) {
    if (state == scrolled) return;
    state = scrolled;
  }
}
