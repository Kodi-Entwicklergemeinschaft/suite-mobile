import 'dart:convert';

import 'package:common_components/src/locality/controller/locality_selection_controller.dart';
import 'package:common_components/src/locality/data/model/locality_child_service.dart';
import 'package:common_components/src/locality/data/model/locality_delivery_model.dart';
import 'package:common_components/src/locality/data/model/locality_model.dart';
import 'package:common_components/src/locality/domain/repo/locality_repo.dart';
import 'package:common_components/src/locality/domain/usecase/fetch_localities_usecase.dart';
import 'package:common_components/src/locality/domain/usecase/fetch_locality_delivery_usecase.dart';
import 'package:common_components/src/locality/state/locality_selection_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:preference_manager/shared_pref.dart';

import '../helpers/provider_container.dart';

const _a = LocalityModel(id: '1', name: 'Alpha');
const _b = LocalityModel(id: '2', name: 'Beta');

class _FakeRepo implements LocalityRepo {
  _FakeRepo({
    this.locations = const [_a, _b],
    this.delivery,
    this.failLocations = false,
    this.failDelivery = false,
  });

  final List<LocalityModel> locations;
  final LocalityDeliveryModel? delivery;
  final bool failLocations;
  final bool failDelivery;

  @override
  Future<List<LocalityModel>> fetchLocalities(String serviceSlug) async {
    if (failLocations) throw Exception('boom');
    return locations;
  }

  @override
  Future<LocalityDeliveryModel> fetchLocalityDelivery(
    String serviceSlug,
    String localityId,
  ) async {
    if (failDelivery) throw Exception('boom');
    return delivery ?? const LocalityDeliveryModel(services: []);
  }
}

class _MockPrefs extends Mock implements AppPreferenceManager {}

void main() {
  late _MockPrefs prefs;

  setUp(() {
    prefs = _MockPrefs();
    when(() => prefs.getStringOrNull(any())).thenReturn(null);
    when(() => prefs.saveString(any(), any())).thenAnswer((_) async => true);
    when(() => prefs.removePreference(any())).thenAnswer((_) async => true);
  });

  ProviderContainer containerFor(_FakeRepo repo) {
    final container = makeContainer(
      overrides: [
        preferenceManagerProvider.overrideWithValue(prefs),
        fetchLocalitiesUsecaseProvider.overrideWithValue(
          FetchLocalitiesUsecase(repo: repo),
        ),
        fetchLocalityDeliveryUsecaseProvider.overrideWithValue(
          FetchLocalityDeliveryUsecase(repo: repo),
        ),
      ],
    );
    container.listen(localitySelectionControllerProvider, (_, __) {});
    return container;
  }

  test('initialize loads locations', () async {
    final container = containerFor(_FakeRepo());
    final controller = container.read(
      localitySelectionControllerProvider.notifier,
    );
    await controller.initialize('slug');
    final state = container.read(localitySelectionControllerProvider);
    expect(state.status, LocalitySelectionStatus.loaded);
    expect(state.serviceSlug, 'slug');
    expect(state.allLocations, [_a, _b]);
    expect(state.selectedLocation, isNull);
    expect(state.recentLocations, isEmpty);
  });

  test('initialize restores the last selected location', () async {
    when(
      () => prefs.getStringOrNull('locality_last_selected_slug'),
    ).thenReturn('2');
    final container = containerFor(_FakeRepo());
    final controller = container.read(
      localitySelectionControllerProvider.notifier,
    );
    await controller.initialize('slug');
    final state = container.read(localitySelectionControllerProvider);
    expect(state.selectedLocation, _b);
  });

  test('initialize ignores an unknown saved location', () async {
    when(
      () => prefs.getStringOrNull('locality_last_selected_slug'),
    ).thenReturn('missing');
    final container = containerFor(_FakeRepo());
    await container
        .read(localitySelectionControllerProvider.notifier)
        .initialize('slug');
    expect(
      container.read(localitySelectionControllerProvider).selectedLocation,
      isNull,
    );
  });

  test('initialize restores recent searches and drops unknown ids', () async {
    when(
      () => prefs.getStringOrNull('locality_recent_searches_slug'),
    ).thenReturn(jsonEncode(['2', 'gone', '1']));
    final container = containerFor(_FakeRepo());
    await container
        .read(localitySelectionControllerProvider.notifier)
        .initialize('slug');
    final state = container.read(localitySelectionControllerProvider);
    expect(state.recentLocations, [_b, _a]);
  });

  test('initialize tolerates malformed recent search json', () async {
    when(
      () => prefs.getStringOrNull('locality_recent_searches_slug'),
    ).thenReturn('not json');
    final container = containerFor(_FakeRepo());
    await container
        .read(localitySelectionControllerProvider.notifier)
        .initialize('slug');
    expect(
      container.read(localitySelectionControllerProvider).recentLocations,
      isEmpty,
    );
  });

  test('initialize records an error when loading fails', () async {
    final container = containerFor(_FakeRepo(failLocations: true));
    await container
        .read(localitySelectionControllerProvider.notifier)
        .initialize('slug');
    final state = container.read(localitySelectionControllerProvider);
    expect(state.status, LocalitySelectionStatus.error);
    expect(state.errorMessage, 'dt_location_load_error');
  });

  test('selectLocation persists recents, last selection and slug', () async {
    final container = containerFor(_FakeRepo());
    final controller = container.read(
      localitySelectionControllerProvider.notifier,
    );
    await controller.initialize('slug');
    controller.selectLocation(_b);
    final state = container.read(localitySelectionControllerProvider);
    expect(state.selectedLocation, _b);
    expect(state.recentLocations, [_b]);
    verify(
      () => prefs.saveString('locality_last_selected_slug', '2'),
    ).called(1);
    verify(
      () =>
          prefs.saveString('locality_recent_searches_slug', jsonEncode(['2'])),
    ).called(1);
    verify(
      () => prefs.saveString('locality_used_slugs', jsonEncode(['slug'])),
    ).called(1);
  });

  test('selecting the same location does not duplicate recents', () async {
    final container = containerFor(_FakeRepo());
    final controller = container.read(
      localitySelectionControllerProvider.notifier,
    );
    await controller.initialize('slug');
    controller.selectLocation(_a);
    controller.selectLocation(_b);
    controller.selectLocation(_a);
    final state = container.read(localitySelectionControllerProvider);
    expect(state.recentLocations, [_a, _b]);
  });

  test('recents are capped at five entries', () async {
    final many = [
      for (var i = 0; i < 7; i++) LocalityModel(id: '$i', name: 'L$i'),
    ];
    final container = containerFor(_FakeRepo(locations: many));
    final controller = container.read(
      localitySelectionControllerProvider.notifier,
    );
    await controller.initialize('slug');
    for (final location in many) {
      controller.selectLocation(location);
    }
    final state = container.read(localitySelectionControllerProvider);
    expect(state.recentLocations.length, 5);
    expect(state.recentLocations.first, many.last);
  });

  test(
    'does not rewrite the used slug list for an already-known slug',
    () async {
      when(
        () => prefs.getStringOrNull('locality_used_slugs'),
      ).thenReturn(jsonEncode(['slug']));
      final container = containerFor(_FakeRepo());
      final controller = container.read(
        localitySelectionControllerProvider.notifier,
      );
      await controller.initialize('slug');
      controller.selectLocation(_a);
      verifyNever(() => prefs.saveString('locality_used_slugs', any()));
    },
  );

  test('clearSelection removes the current selection', () async {
    final container = containerFor(_FakeRepo());
    final controller = container.read(
      localitySelectionControllerProvider.notifier,
    );
    await controller.initialize('slug');
    controller.selectLocation(_a);
    controller.clearSelection();
    expect(
      container.read(localitySelectionControllerProvider).selectedLocation,
      isNull,
    );
  });

  test('confirmLocation returns null without a selection', () async {
    final container = containerFor(_FakeRepo());
    final controller = container.read(
      localitySelectionControllerProvider.notifier,
    );
    await controller.initialize('slug');
    expect(await controller.confirmLocation(), isNull);
  });

  test('confirmLocation returns the delivery for the selection', () async {
    const delivery = LocalityDeliveryModel(
      services: [
        LocalityChildService(
          id: 's1',
          title: 'Service',
          actionType: 'list',
          actionConfig: {},
        ),
      ],
    );
    final container = containerFor(_FakeRepo(delivery: delivery));
    final controller = container.read(
      localitySelectionControllerProvider.notifier,
    );
    await controller.initialize('slug');
    controller.selectLocation(_a);
    final result = await controller.confirmLocation();
    expect(result, delivery);
    final state = container.read(localitySelectionControllerProvider);
    expect(state.status, LocalitySelectionStatus.loaded);
  });

  test('confirmLocation handles failures', () async {
    final container = containerFor(_FakeRepo(failDelivery: true));
    final controller = container.read(
      localitySelectionControllerProvider.notifier,
    );
    await controller.initialize('slug');
    controller.selectLocation(_a);
    expect(await controller.confirmLocation(), isNull);
    final state = container.read(localitySelectionControllerProvider);
    expect(state.errorMessage, 'dt_location_load_error');
  });

  test('reset returns to the initial state', () async {
    final container = containerFor(_FakeRepo());
    final controller = container.read(
      localitySelectionControllerProvider.notifier,
    );
    await controller.initialize('slug');
    controller.reset();
    final state = container.read(localitySelectionControllerProvider);
    expect(state.status, LocalitySelectionStatus.initial);
    expect(state.serviceSlug, '');
  });

  test('clearAllPersistedData removes stored slugs and selections', () async {
    when(
      () => prefs.getStringOrNull('locality_used_slugs'),
    ).thenReturn(jsonEncode(['a', 'b']));
    await LocalitySelectionController.clearAllPersistedData(prefs);
    verify(() => prefs.removePreference('locality_last_selected_a')).called(1);
    verify(() => prefs.removePreference('locality_last_selected_b')).called(1);
    verify(() => prefs.removePreference('locality_used_slugs')).called(1);
  });

  test('clearAllPersistedData handles no stored slugs', () async {
    await LocalitySelectionController.clearAllPersistedData(prefs);
    verify(() => prefs.removePreference('locality_used_slugs')).called(1);
  });
}
