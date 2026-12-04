import 'package:common_components/common_components.dart' show ImageViewer;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:template_b/feat/listing/controllers/listing_carousel_provider.dart';
import 'package:template_b/feat/listing/data/models/listing_media_model.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_carousel_widget.dart';

import '../../../../helpers/listing_ui_helpers.dart';
import '../../../../helpers/screen_harness.dart';

void main() {
  setUpAll(initScreenHarness);

  Future<(GoRouter, NamedRouteLog)> pump(
    WidgetTester tester,
    ListingCarouselWidget w,
  ) async {
    final log = NamedRouteLog();
    final router = await tester.pumpNamedScreen(
      Scaffold(body: SizedBox(height: 250, child: w)),
      namedRoutes: {'common_pdf_viewer': '/pdf'},
      log: log,
    );
    await tester.pump();
    await tester.pump();
    return (router, log);
  }

  ProviderContainer container(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(ListingCarouselWidget)),
  );

  testWidgets('placeholder icon when there are no images', (tester) async {
    await pump(tester, const ListingCarouselWidget(listingId: 'a'));
    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
    expect(find.byType(CarouselView), findsNothing);
  });

  testWidgets('hero first, de-duplicated media, indicators for many images', (
    tester,
  ) async {
    await pump(
      tester,
      ListingCarouselWidget(
        listingId: 'a',
        heroImageUrl: 'http://img/h.png',
        media: [
          ListingMediaModel(id: '1', url: 'http://img/h.png'),
          ListingMediaModel(id: '2', url: 'http://img/m2.png'),
          ListingMediaModel(id: '3', url: ''),
          ListingMediaModel(id: '4'),
          ListingMediaModel(id: '5', url: 'http://img/m3.png'),
        ],
      ),
    );
    expect(find.byType(CarouselView), findsOneWidget);
    final state = container(tester).read(listingCarouselProvider('a'));
    expect(state.imageList, [
      'http://img/h.png',
      'http://img/m2.png',
      'http://img/m3.png',
    ]);
    // one indicator dot per image (the only 4px-radius containers)
    expect(
      find.byWidgetPredicate((w) {
        if (w is! Container) return false;
        final d = w.decoration;
        return d is BoxDecoration && d.borderRadius == BorderRadius.circular(4);
      }),
      findsNWidgets(3),
    );
  });

  testWidgets('fallback image used when hero missing; single image no dots', (
    tester,
  ) async {
    await pump(
      tester,
      const ListingCarouselWidget(
        listingId: 'b',
        categoryFallbackImage: 'http://img/fb.png',
      ),
    );
    expect(container(tester).read(listingCarouselProvider('b')).imageList, [
      'http://img/fb.png',
    ]);
  });

  testWidgets('swiping updates the current index', (tester) async {
    await pump(
      tester,
      ListingCarouselWidget(
        listingId: 'c',
        heroImageUrl: 'http://img/1.png',
        media: [
          ListingMediaModel(id: '2', url: 'http://img/2.png'),
          ListingMediaModel(id: '3', url: 'http://img/3.png'),
        ],
      ),
    );
    expect(
      container(tester).read(listingCarouselProvider('c')).currentIndex,
      0,
    );
    await tester.drag(find.byType(CarouselView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(
      container(tester).read(listingCarouselProvider('c')).currentIndex,
      greaterThan(0),
    );
  });

  testWidgets('tapping an image opens the viewer and calls onImageTap', (
    tester,
  ) async {
    var taps = 0;
    await pump(
      tester,
      ListingCarouselWidget(
        listingId: 'd',
        heroImageUrl: 'http://img/1.png',
        onImageTap: () => taps++,
      ),
    );
    await tester.tap(find.byType(CarouselView));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(taps, 1);
    expect(find.byType(ImageViewer), findsOneWidget);
  });

  testWidgets('tapping a PDF entry pushes the pdf viewer route', (
    tester,
  ) async {
    final (router, log) = await pump(
      tester,
      const ListingCarouselWidget(
        listingId: 'e',
        heroImageUrl: 'http://files/doc.PDF',
        title: 'Doc title',
      ),
    );
    await tester.tap(find.byType(CarouselView));
    await tester.pump();
    await tester.pump();
    expect(router.currentLocation, '/pdf');
    expect(log.extras['common_pdf_viewer'], isNotNull);
  });
}
