import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../state/listing_carousel_state.dart';

/// Scoped per listing id, mirroring [listingDetailProvider] — listing detail
/// screens can stack (e.g. viewing a related listing pushes another
/// instance), so each instance's carousel must be isolated.
final listingCarouselProvider = NotifierProvider.autoDispose
    .family<ListingCarouselNotifier, ListingCarouselState, String>(
      (listingId) => ListingCarouselNotifier(),
    );

class ListingCarouselNotifier extends Notifier<ListingCarouselState> {
  @override
  ListingCarouselState build() => const ListingCarouselState();

  /// Must be called once, synchronously, from the owning widget's
  /// `initState` — preserves today's "derive image list once, no
  /// reactivity to widget-param changes" behavior.
  void seed(List<String> images) {
    state = state.copyWith(imageList: images);
  }

  void setCurrentIndex(int index) {
    state = state.copyWith(currentIndex: index);
  }

  void replaceImageAt(int index, String url) {
    if (index >= state.imageList.length) return;
    final updated = List<String>.from(state.imageList)..[index] = url;
    state = state.copyWith(imageList: updated);
  }
}
