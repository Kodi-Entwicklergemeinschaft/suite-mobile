import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/routes/app_routes.dart';
import '../../controllers/listing_carousel_provider.dart';
import '../../data/models/listing_media_model.dart';

/// Image carousel widget for listing detail screen using Material 3 CarouselView
class ListingCarouselWidget extends ConsumerStatefulWidget {
  final String listingId;
  final String? heroImageUrl;
  final String? categoryFallbackImage;
  final List<ListingMediaModel>? media;
  final VoidCallback? onImageTap;

  /// Title used for the PDF viewer's app bar when a carousel entry is a PDF
  /// (see [_isPdf]) and gets tapped — ignored otherwise.
  final String? title;

  const ListingCarouselWidget({
    Key? key,
    required this.listingId,
    this.heroImageUrl,
    this.categoryFallbackImage,
    this.media,
    this.onImageTap,
    this.title,
  }) : super(key: key);

  @override
  ConsumerState<ListingCarouselWidget> createState() =>
      _ListingCarouselWidgetState();
}

class _ListingCarouselWidgetState extends ConsumerState<ListingCarouselWidget> {
  late CarouselController _carouselController;

  bool _isPdf(String url) => url.toLowerCase().endsWith('.pdf');

  void _openImageViewer(List<String> imageList, int currentIndex) {
    final current = imageList[currentIndex];
    // ImageViewer only knows how to display images — a PDF entry opens the
    // dedicated PDF viewer route instead, same as CommonWebViewWidget does
    // for PDF links elsewhere in the app.
    if (_isPdf(current)) {
      context.pushNamed(
        AppRouteConstants.commonPdfViewer.name,
        extra: CommonPdfViewerWidgetParams(
          url: current,
          title: widget.title ?? '',
        ),
      );
      return;
    }
    ImageViewer.show(context, images: imageList, initialIndex: currentIndex);
  }

  @override
  void initState() {
    super.initState();
    _carouselController = CarouselController();
    // Deferred — Riverpod disallows mutating a provider synchronously from
    // initState (still considered "mid widget-tree-build"), same reasoning
    // as the Future.microtask usage in locality_filter_screen.dart.
    Future.microtask(
      () => ref
          .read(listingCarouselProvider(widget.listingId).notifier)
          .seed(_getImageList()),
    );
  }

  @override
  void dispose() {
    _carouselController.dispose();
    super.dispose();
  }

  void _onScrollNotification(
    ScrollNotification notification,
    int itemCount,
    int currentIndex,
  ) {
    if (notification is ScrollUpdateNotification && itemCount > 0) {
      final metrics = notification.metrics;
      final itemWidth = metrics.viewportDimension;

      // Calculate current page based on scroll offset
      final currentPage = (metrics.pixels / itemWidth).round();

      if (currentPage != currentIndex &&
          currentPage >= 0 &&
          currentPage < itemCount) {
        ref
            .read(listingCarouselProvider(widget.listingId).notifier)
            .setCurrentIndex(currentPage);
      }
    }
  }

  List<String> _getImageList() {
    final images = <String>[];
    final addedUrls = <String>{};

    // Add hero image first, fall back to categoryFallbackImage
    final primaryImage = (widget.heroImageUrl?.isNotEmpty == true)
        ? widget.heroImageUrl!
        : (widget.categoryFallbackImage?.isNotEmpty == true)
        ? widget.categoryFallbackImage!
        : null;

    if (primaryImage != null) {
      images.add(primaryImage);
      addedUrls.add(primaryImage);
    }

    // Add media images (skip if already added as hero image)
    if (widget.media != null && widget.media!.isNotEmpty) {
      for (final mediaItem in widget.media!) {
        if (mediaItem.url != null &&
            mediaItem.url!.isNotEmpty &&
            !addedUrls.contains(mediaItem.url!)) {
          images.add(mediaItem.url!);
          addedUrls.add(mediaItem.url!);
        }
      }
    }

    return images;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final carouselState = ref.watch(listingCarouselProvider(widget.listingId));
    final imageList = carouselState.imageList;
    final currentIndex = carouselState.currentIndex;

    // If no images, show placeholder
    if (imageList.isEmpty) {
      return Container(
        width: double.infinity,
        height: 250.h,
        color: theme.colorScheme.surfaceContainerHighest,
        child: Icon(
          Icons.image_not_supported_outlined,
          color: theme.colorScheme.onSurface,
          size: 48,
        ),
      );
    }

    // Always show carousel using Material 3 CarouselView with indicators on top
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: theme.dividerTheme.color!, width: 1.w),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10.r),
            child: NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification notification) {
                _onScrollNotification(
                  notification,
                  imageList.length,
                  currentIndex,
                );
                return false;
              },
              child: CarouselView(
                onTap: (value) {
                  _openImageViewer(imageList, currentIndex);
                  widget.onImageTap?.call();
                },
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadiusGeometry.circular(10.r),
                ),
                controller: _carouselController,
                itemExtent: double.infinity,
                itemSnapping: true,
                children: List.generate(
                  imageList.length,
                  (index) => Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    // A PDF entry can't be decoded as an image — render its
                    // first page instead of letting CommonImage fail.
                    child: _isPdf(imageList[index])
                        ? PdfThumbnail(
                            url: imageList[index],
                            fit: BoxFit.cover,
                            errorBuilder: (context) =>
                                (widget.categoryFallbackImage?.isNotEmpty ==
                                    true)
                                ? CommonImage(
                                    imagePath: widget.categoryFallbackImage!,
                                    fit: BoxFit.cover,
                                    label: 'Listing image ${index + 1}',
                                  )
                                : const Icon(Icons.picture_as_pdf, size: 48),
                          )
                        : CommonImage(
                            imagePath: imageList[index],
                            fit: BoxFit.cover,
                            label: 'Listing image ${index + 1}',
                            errorWidget:
                                (index == 0 &&
                                    widget.heroImageUrl?.isNotEmpty == true &&
                                    widget.categoryFallbackImage?.isNotEmpty ==
                                        true &&
                                    widget.heroImageUrl !=
                                        widget.categoryFallbackImage)
                                ? (context, error, stack) {
                                    WidgetsBinding.instance
                                        .addPostFrameCallback((_) {
                                          if (!mounted) return;
                                          final notifier = ref.read(
                                            listingCarouselProvider(
                                              widget.listingId,
                                            ).notifier,
                                          );
                                          if (ref
                                              .read(
                                                listingCarouselProvider(
                                                  widget.listingId,
                                                ),
                                              )
                                              .imageList
                                              .isNotEmpty) {
                                            notifier.replaceImageAt(
                                              0,
                                              widget.categoryFallbackImage!,
                                            );
                                          }
                                        });
                                    return CommonImage(
                                      imagePath: widget.categoryFallbackImage!,
                                      fit: BoxFit.cover,
                                      label: 'Listing image ${index + 1}',
                                    );
                                  }
                                : null,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Carousel indicators positioned at bottom (only show if more than one image)
        if (imageList.length > 1)
          Positioned(
            bottom: 12.h,
            child: ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  imageList.length,
                  (index) => Container(
                    height: 8.h,
                    width: currentIndex == index ? 24.w : 8.w,
                    margin: EdgeInsets.symmetric(horizontal: 4.w),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4.r),
                      color: currentIndex == index
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outline.withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
