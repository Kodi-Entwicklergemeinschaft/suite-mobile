class ListingCarouselState {
  final int currentIndex;
  final List<String> imageList;

  const ListingCarouselState({
    this.currentIndex = 0,
    this.imageList = const [],
  });

  ListingCarouselState copyWith({int? currentIndex, List<String>? imageList}) {
    return ListingCarouselState(
      currentIndex: currentIndex ?? this.currentIndex,
      imageList: imageList ?? this.imageList,
    );
  }
}
