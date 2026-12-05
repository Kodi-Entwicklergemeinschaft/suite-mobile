import 'dart:async';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/fav/controller/fav_controller.dart';
import 'package:template_b/feat/fav/data/models/response/get_favourites_response_model.dart';
import 'package:template_b/feat/fav/domain/usecase/fav_usecase.dart';
import 'package:template_b/feat/fav/presentation/fav_screen.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_item_widget.dart';

import '../../helpers/small_features_fakes.dart';

class _MockGet extends Mock implements GetFavouritesUsecase {}

void main() {
  late _MockGet get;
  setUp(() => get = _MockGet());

  List<Override> overrides() => [
    getFavouritesUsecaseProvider.overrideWithValue(get),
    authStateProvider.overrideWith(() => FakeAuthNotifier(true)),
  ];

  testWidgets('shows progress indicator while loading', (tester) async {
    final completer =
        Completer<Either<Exception, GetFavouritesResponseModel>>();
    when(() => get(page: 1)).thenAnswer((_) => completer.future);
    await tester.pumpL10n(const FavScreen(), overrides: overrides());
    await tester.pump();
    expect(find.byType(CommonCircularProgessIndicator), findsOneWidget);
    completer.complete(Right(GetFavouritesResponseModel(items: [])));
    await tester.pump();
  });

  testWidgets('shows empty message when no favourites', (tester) async {
    when(
      () => get(page: 1),
    ).thenAnswer((_) async => Right(GetFavouritesResponseModel(items: [])));
    await tester.pumpL10n(const FavScreen(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.text('no_favourites'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
  });

  testWidgets('shows error + retry which reloads', (tester) async {
    when(() => get(page: 1)).thenAnswer((_) async => Left(Exception('x')));
    await tester.pumpL10n(const FavScreen(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.text('errorTitle'), findsOneWidget);
    expect(find.text('retryButton'), findsOneWidget);

    when(
      () => get(page: 1),
    ).thenAnswer((_) async => Right(GetFavouritesResponseModel(items: [])));
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    await tester.pump();
    expect(find.text('errorTitle'), findsNothing);
    expect(find.text('no_favourites'), findsOneWidget);
    verify(() => get(page: 1)).called(2);
  });

  testWidgets('custom title is used in the app bar', (tester) async {
    when(
      () => get(page: 1),
    ).thenAnswer((_) async => Right(GetFavouritesResponseModel(items: [])));
    await tester.pumpL10n(
      const FavScreen(title: 'My Faves'),
      overrides: overrides(),
    );
    await tester.pump();
    expect(find.text('My Faves'), findsOneWidget);
  });

  testWidgets('renders a listing item per favourite', (tester) async {
    when(() => get(page: 1)).thenAnswer(
      (_) async => Right(
        GetFavouritesResponseModel(
          items: [
            ListingModel(id: '1', title: 'First'),
            ListingModel(id: '2', title: 'Second'),
          ],
          meta: GetFavouritesMeta(hasNextPage: false),
        ),
      ),
    );
    await tester.pumpL10n(const FavScreen(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.byType(ListingItemWidget), findsNWidgets(2));
    expect(find.text('First'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FavScreen)),
    );
    expect(container.read(favControllerProvider).items, hasLength(2));
  });
}
