import 'dart:async';

import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/parking/data/models/parking_spot_model.dart';
import 'package:template_b/feat/parking/domain/usecases/get_parking_spaces_usecase.dart';
import 'package:template_b/feat/parking/presentation/parking_screen.dart';

import '../../helpers/small_features_fakes.dart';

class _MockUc extends Mock implements GetParkingSpacesUseCase {}

class _MockLauncher extends Mock implements LauncherHandler {}

ParkingSpotModel spot(String id, {int total = 10, int free = 4}) =>
    ParkingSpotModel(
      id: id,
      parkingSiteId: 's',
      name: 'Spot $id',
      lat: 49.5,
      lng: 9.25,
      totalSlots: total,
      availableSlots: free,
      occupiedSlots: total - free,
    );

void main() {
  late _MockUc uc;
  late _MockLauncher launcher;

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(Uri.parse('geo:0,0'));
  });

  setUp(() {
    uc = _MockUc();
    launcher = _MockLauncher();
    when(() => launcher.launch(any())).thenAnswer((_) async {});
  });

  List<Override> overrides() => [
    getParkingSpacesUseCaseProvider.overrideWithValue(uc),
    launcherHandler.overrideWithValue(launcher),
  ];

  testWidgets('shows loading indicator then spots', (tester) async {
    final completer = Completer<Either<Exception, List<ParkingSpotModel>>>();
    when(() => uc.call(any())).thenAnswer((_) => completer.future);
    await tester.pumpL10n(const ParkingScreen(), overrides: overrides());
    await tester.pump();
    expect(find.byType(CommonCircularProgessIndicator), findsOneWidget);
    completer.complete(Right([spot('A'), spot('B')]));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CommonCircularProgessIndicator), findsNothing);
    expect(find.text('Spot A'), findsOneWidget);
    expect(find.text('Spot B'), findsOneWidget);
  });

  testWidgets('renders free and total counts', (tester) async {
    when(
      () => uc.call(any()),
    ).thenAnswer((_) async => Right([spot('A', total: 25, free: 7)]));
    await tester.pumpL10n(const ParkingScreen(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.text('7'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
    expect(find.text('parking_free'), findsOneWidget);
    expect(find.text('parking_total'), findsOneWidget);
  });

  testWidgets('zero total slots does not crash', (tester) async {
    when(
      () => uc.call(any()),
    ).thenAnswer((_) async => Right([spot('A', total: 0, free: 0)]));
    await tester.pumpL10n(const ParkingScreen(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.text('Spot A'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty list shows no data text', (tester) async {
    when(() => uc.call(any())).thenAnswer((_) async => const Right([]));
    await tester.pumpL10n(const ParkingScreen(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.text('no_parking_data_text'), findsOneWidget);
  });

  testWidgets('error shows retry which reloads', (tester) async {
    when(() => uc.call(any())).thenAnswer((_) async => Left(Exception('x')));
    await tester.pumpL10n(const ParkingScreen(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    expect(find.text('no_parking_data_text'), findsOneWidget);
    expect(find.text('retryButton'), findsOneWidget);

    when(() => uc.call(any())).thenAnswer((_) async => Right([spot('A')]));
    await tester.tap(find.text('retryButton'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Spot A'), findsOneWidget);
    expect(find.text('retryButton'), findsNothing);
    verify(() => uc.call(any())).called(2);
  });

  testWidgets('title falls back to translation key and custom title wins', (
    tester,
  ) async {
    when(() => uc.call(any())).thenAnswer((_) async => const Right([]));
    await tester.pumpL10n(const ParkingScreen(), overrides: overrides());
    await tester.pump();
    expect(find.text('parking'), findsOneWidget);
    await tester.pumpL10n(
      const ParkingScreen(title: 'Park & Ride'),
      overrides: overrides(),
    );
    await tester.pump();
    expect(find.text('Park & Ride'), findsOneWidget);
  });

  testWidgets('open maps launches geo uri with coordinates', (tester) async {
    when(() => uc.call(any())).thenAnswer((_) async => Right([spot('A')]));
    await tester.pumpL10n(const ParkingScreen(), overrides: overrides());
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('open_maps'));
    await tester.pump();
    final uri =
        verify(() => launcher.launch(captureAny())).captured.single as Uri;
    expect(uri.scheme, 'geo');
    expect(uri.toString(), contains('49.5,9.25'));
    expect(uri.toString(), contains('Spot'));
  });

  testWidgets('divider shown between cards but not after the last', (
    tester,
  ) async {
    when(
      () => uc.call(any()),
    ).thenAnswer((_) async => Right([spot('A'), spot('B'), spot('C')]));
    await tester.pumpL10n(
      const ParkingScreen(),
      overrides: overrides(),
      surfaceSize: const Size(375, 3000),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(Divider), findsNWidgets(2));
  });
}
