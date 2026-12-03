import 'dart:convert';

import 'package:common_components/src/locality/data/model/locality_delivery_model.dart';
import 'package:common_components/src/widgets/multi_drop_down/multi_dropdown.dart';
import 'package:common_components/src/locality/data/model/locality_model.dart';
import 'package:common_components/src/locality/domain/repo/locality_repo.dart';
import 'package:common_components/src/locality/domain/usecase/fetch_localities_usecase.dart';
import 'package:common_components/src/locality/domain/usecase/fetch_locality_delivery_usecase.dart';
import 'package:common_components/src/locality/presentation/locality_selection_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:preference_manager/shared_pref.dart';

import '../helpers/widget_harness.dart';

const _a = LocalityModel(id: '1', name: 'Alpha');
const _b = LocalityModel(id: '2', name: 'Beta');

class _FakeRepo implements LocalityRepo {
  _FakeRepo({this.fail = false, this.locations = const [_a, _b]});

  final bool fail;
  final List<LocalityModel> locations;
  final List<String> requestedSlugs = [];

  @override
  Future<List<LocalityModel>> fetchLocalities(String serviceSlug) async {
    requestedSlugs.add(serviceSlug);
    if (fail) throw Exception('boom');
    return locations;
  }

  @override
  Future<LocalityDeliveryModel> fetchLocalityDelivery(
    String serviceSlug,
    String localityId,
  ) async =>
      const LocalityDeliveryModel(services: []);
}

class _Screen extends LocalitySelectionScreen {
  const _Screen({
    super.serviceSlug,
    this.card = false,
    required this.onConfirmedCb,
  });

  final bool card;
  final void Function(LocalityDeliveryModel delivery, LocalityModel location)
      onConfirmedCb;

  @override
  String get defaultServiceSlug => 'default-slug';

  @override
  bool get useCardLayout => card;

  @override
  void onConfirmed(
    BuildContext context,
    WidgetRef ref,
    LocalityDeliveryModel delivery,
    LocalityModel selectedLocation,
  ) =>
      onConfirmedCb(delivery, selectedLocation);

  @override
  ConsumerState<_Screen> createState() => _ScreenState();
}

class _ScreenState extends LocalitySelectionScreenState<_Screen> {}

class _MockPrefs extends Mock implements AppPreferenceManager {}

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  late _MockPrefs prefs;

  setUp(() {
    prefs = _MockPrefs();
    when(() => prefs.getStringOrNull(any())).thenReturn(null);
    when(() => prefs.saveString(any(), any())).thenAnswer((_) async => true);
  });

  List<Override> overrides(_FakeRepo repo) => [
        preferenceManagerProvider.overrideWithValue(prefs),
        fetchLocalitiesUsecaseProvider.overrideWithValue(
          FetchLocalitiesUsecase(repo: repo),
        ),
        fetchLocalityDeliveryUsecaseProvider.overrideWithValue(
          FetchLocalityDeliveryUsecase(repo: repo),
        ),
      ];

  testWidgets('loads locations and confirms a selection', (tester) async {
    final repo = _FakeRepo();
    LocalityDeliveryModel? delivery;
    LocalityModel? location;
    await tester.pumpWidgetApp(
      _Screen(
        serviceSlug: 'custom',
        onConfirmedCb: (d, l) {
          delivery = d;
          location = l;
        },
      ),
      overrides: overrides(repo),
    );
    await tester.pumpAndSettle();
    expect(repo.requestedSlugs, ['custom']);

    await tester.tap(find.byType(MultiSelectDropdown<LocalityModel>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('dt_confirm'));
    await tester.pumpAndSettle();
    expect(delivery, isNotNull);
    expect(location, _a);
  });

  testWidgets('falls back to the default slug', (tester) async {
    final repo = _FakeRepo();
    await tester.pumpWidgetApp(
      _Screen(onConfirmedCb: (_, __) {}),
      overrides: overrides(repo),
    );
    await tester.pumpAndSettle();
    expect(repo.requestedSlugs, ['default-slug']);
  });

  testWidgets('shows the error hint when loading fails', (tester) async {
    await tester.pumpWidgetApp(
      _Screen(onConfirmedCb: (_, __) {}),
      overrides: overrides(_FakeRepo(fail: true)),
    );
    await tester.pumpAndSettle();
    expect(find.text('dt_location_load_error'), findsOneWidget);
  });

  testWidgets('confirm is disabled without a selection', (tester) async {
    var confirmed = 0;
    await tester.pumpWidgetApp(
      _Screen(onConfirmedCb: (_, __) => confirmed++),
      overrides: overrides(_FakeRepo()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('dt_confirm'));
    await tester.pumpAndSettle();
    expect(confirmed, 0);
  });

  testWidgets('card layout shows the heading and recent searches', (
    tester,
  ) async {
    when(
      () => prefs.getStringOrNull('locality_recent_searches_default-slug'),
    ).thenReturn(jsonEncode(['2']));
    await tester.pumpWidgetApp(
      _Screen(card: true, onConfirmedCb: (_, __) {}),
      overrides: overrides(_FakeRepo()),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.location_on_outlined), findsOneWidget);
    expect(find.text('dt_recent_searches'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);

    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('dt_confirm'));
    await tester.pumpAndSettle();
    expect(find.text('dt_confirm'), findsOneWidget);
  });

  testWidgets('plain layout labels the dropdown', (tester) async {
    await tester.pumpWidgetApp(
      _Screen(onConfirmedCb: (_, __) {}),
      overrides: overrides(_FakeRepo(locations: const [])),
    );
    await tester.pumpAndSettle();
    expect(find.text('dt_location'), findsOneWidget);
    expect(find.byIcon(Icons.location_on_outlined), findsNothing);
  });
}
