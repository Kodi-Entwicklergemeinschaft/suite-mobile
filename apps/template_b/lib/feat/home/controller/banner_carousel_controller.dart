import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/feat/home/state/banner_carousel_state.dart';

/// Not a `.family` — `BannerWidget` is instantiated exactly once per app
/// session, from `HomeScreen` (a `const`, param-less, single-route tab that
/// is never pushed on top of itself). See `home_mapper.dart#_buildBanner`.
final bannerCarouselProvider =
    NotifierProvider.autoDispose<BannerCarouselNotifier, BannerCarouselState>(
      () => BannerCarouselNotifier(),
    );

class BannerCarouselNotifier extends Notifier<BannerCarouselState> {
  @override
  BannerCarouselState build() => const BannerCarouselState();

  void setCurrentPage(int index) {
    state = state.copyWith(currentPage: index);
  }

  void setCardHeight(int index, double height) {
    if (state.cardHeights[index] == height) return;
    final updated = Map<int, double>.from(state.cardHeights)..[index] = height;
    state = state.copyWith(cardHeights: updated);
  }
}
