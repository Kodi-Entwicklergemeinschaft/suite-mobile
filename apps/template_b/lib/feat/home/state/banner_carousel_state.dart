class BannerCarouselState {
  final int currentPage;

  /// Measured heights keyed by banner index; updated after each card lays out.
  final Map<int, double> cardHeights;

  const BannerCarouselState({
    this.currentPage = 0,
    this.cardHeights = const {},
  });

  BannerCarouselState copyWith({
    int? currentPage,
    Map<int, double>? cardHeights,
  }) {
    return BannerCarouselState(
      currentPage: currentPage ?? this.currentPage,
      cardHeights: cardHeights ?? this.cardHeights,
    );
  }
}
