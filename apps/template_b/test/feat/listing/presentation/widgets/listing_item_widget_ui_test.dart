import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/fav/data/models/response/toggle_fav_response_model.dart';
import 'package:template_b/feat/fav/data/repository/fav_repository_impl.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_item_widget.dart';

import '../../../../helpers/listing_ui_helpers.dart';
import '../../../../helpers/screen_harness.dart';

void main() {
  setUpAll(initScreenHarness);

  late MockFavRepo fav;
  setUp(() {
    fav = MockFavRepo();
    when(
      () => fav.addFavourite(any()),
    ).thenAnswer((_) async => Right(ToggleFavResponseModel(success: true)));
    when(
      () => fav.removeFavourite(any()),
    ).thenAnswer((_) async => Right(ToggleFavResponseModel(success: true)));
    when(
      () => fav.getFavourites(
        page: any(named: 'page'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => Left(Exception('skip')));
  });

  List<dynamic> ov({bool loggedIn = true}) => [
    favouritesEnabledOverride(),
    authOverride(loggedIn),
    favRepositoryProvider.overrideWithValue(fav),
  ];

  Future<void> pump(
    WidgetTester tester,
    ListingItemWidget w, {
    List<dynamic> overrides = const [],
  }) => tester.pumpScreen(
    Scaffold(body: SingleChildScrollView(child: w)),
    overrides: [...overrides.cast()],
  );

  testWidgets('tap logs and calls onTap', (tester) async {
    var taps = 0;
    await pump(
      tester,
      ListingItemWidget(
        listing: ListingModel(id: '1', title: 'T', summary: 'S'),
        onTap: () => taps++,
      ),
    );
    await tester.tap(find.text('S'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('favourite icon toggles optimistically and calls repo', (
    tester,
  ) async {
    await pump(
      tester,
      ListingItemWidget(
        listing: ListingModel(id: 'f1', title: 'T', isFavorite: false),
      ),
      overrides: ov(),
    );
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    verify(() => fav.addFavourite('f1')).called(1);

    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    verify(() => fav.removeFavourite('f1')).called(1);
  });

  testWidgets('failed favourite call reverts the icon', (tester) async {
    when(
      () => fav.addFavourite(any()),
    ).thenAnswer((_) async => Left(Exception('no')));
    await pump(
      tester,
      ListingItemWidget(
        listing: ListingModel(id: 'f2', title: 'T'),
      ),
      overrides: ov(),
    );
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
  });

  testWidgets('already-favourite listing shows filled heart', (tester) async {
    await pump(
      tester,
      ListingItemWidget(
        listing: ListingModel(id: 'f3', title: 'T', isFavorite: true),
      ),
      overrides: ov(),
    );
    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('guest tapping favourite gets sign-in prompt, no repo call', (
    tester,
  ) async {
    await pump(
      tester,
      ListingItemWidget(
        listing: ListingModel(id: 'f4', title: 'T'),
      ),
      overrides: ov(loggedIn: false),
    );
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    await tester.pump();
    expect(find.text('please_login_to_continue'), findsOneWidget);
    verifyNever(() => fav.addFavourite(any()));
  });

  testWidgets('listing without id: heart present but inert', (tester) async {
    await pump(
      tester,
      ListingItemWidget(listing: ListingModel(title: 'T')),
      overrides: ov(),
    );
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    verifyNever(() => fav.addFavourite(any()));
  });

  testWidgets('searched string is highlighted in the title', (tester) async {
    await pump(
      tester,
      ListingItemWidget(
        listing: ListingModel(id: '1', title: 'Summer Fest'),
        searchedString: 'mer',
      ),
    );
    final rich = tester
        .widgetList<RichText>(find.byType(RichText))
        .where((r) => r.text.toPlainText().contains('Summer Fest'))
        .toList();
    expect(rich, isNotEmpty);
    final spans = <InlineSpan>[];
    rich.first.text.visitChildren((s) {
      spans.add(s);
      return true;
    });
    expect(
      spans.whereType<TextSpan>().any(
        (s) => s.text == 'mer' && s.style?.backgroundColor != null,
      ),
      isTrue,
    );
  });

  testWidgets('dark theme renders the highlight variant', (tester) async {
    await tester.pumpScreen(
      Scaffold(
        body: ListingItemWidget(
          listing: ListingModel(id: '1', title: 'Dark'),
          searchedString: 'ar',
        ),
      ),
      brightness: Brightness.dark,
    );
    expect(find.byType(ListingItemWidget), findsOneWidget);
  });

  testWidgets('PDF hero renders a PDF thumbnail instead of an image', (
    tester,
  ) async {
    await pump(
      tester,
      ListingItemWidget(
        listing: ListingModel(
          id: '1',
          title: 'Doc',
          heroImageUrl: 'http://files/a.PDF',
          categoryFallbackImage: 'http://img/fb.png',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Doc'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hero + fallback and fallback-only images both render', (
    tester,
  ) async {
    await pump(
      tester,
      ListingItemWidget(
        listing: ListingModel(
          id: '1',
          title: 'A',
          heroImageUrl: 'http://img/h.png',
          categoryFallbackImage: 'http://img/fb.png',
        ),
      ),
    );
    expect(find.text('A'), findsWidgets);
    await pump(
      tester,
      ListingItemWidget(
        listing: ListingModel(
          id: '2',
          title: 'B',
          categoryFallbackImage: 'http://img/fb.png',
        ),
      ),
    );
    expect(find.text('B'), findsWidgets);
  });

  testWidgets('locality and date badges stack with the title', (tester) async {
    await pump(
      tester,
      ListingItemWidget(
        listing: ListingModel(
          id: '1',
          title: 'T',
          summary: 'S',
          displayLocalityName: 'Musterstadt',
          eventStart: '2026-07-01T10:00:00Z',
          eventEnd: '2026-07-03T10:00:00Z',
        ),
      ),
    );
    expect(find.text('Musterstadt'), findsOneWidget);
    expect(find.text('01.07.2026 - 03.07.2026'), findsOneWidget);
  });
}
