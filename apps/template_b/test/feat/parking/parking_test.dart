import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/feat/parking/controller/parking_controller.dart';
import 'package:template_b/feat/parking/data/models/parking_spaces_response_model.dart';
import 'package:template_b/feat/parking/data/models/parking_spot_model.dart';
import 'package:template_b/feat/parking/data/repositories/parking_repository_impl.dart';
import 'package:template_b/feat/parking/data/service/parking_service.dart';
import 'package:template_b/feat/parking/domain/repositories/parking_repository.dart';
import 'package:template_b/feat/parking/domain/usecases/get_parking_spaces_usecase.dart';
import 'package:template_b/feat/parking/state/parking_state.dart';

import '../../helpers/mocks.dart';
import '../../helpers/provider_container.dart';

class MockParkingService extends Mock implements ParkingService {}

class MockParkingRepo extends Mock implements ParkingRepository {}

class MockGetParking extends Mock implements GetParkingSpacesUseCase {}

ParkingSpotModel spot(String id, {int total = 10, int free = 4}) =>
    ParkingSpotModel(
      id: id,
      parkingSiteId: 'site-$id',
      name: 'Spot $id',
      lat: 49.8,
      lng: 9.9,
      totalSlots: total,
      availableSlots: free,
      occupiedSlots: total - free,
    );

void main() {
  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  group('ParkingSpotModel', () {
    test('fromJson parses all fields', () {
      final m = ParkingSpotModel.fromJson({
        'id': 'a',
        'parkingSiteId': 's',
        'name': 'N',
        'lat': 49,
        'lng': 9.5,
        'totalSlots': 10,
        'availableSlots': 3,
        'occupiedSlots': 7,
        'lastObservedAt': 'x',
        'syncedAt': 'y',
      });
      expect(m.id, 'a');
      expect(m.lat, 49.0);
      expect(m.lng, 9.5);
      expect(m.totalSlots, 10);
      expect(m.availableSlots, 3);
      expect(m.occupiedSlots, 7);
      expect(m.lastObservedAt, 'x');
      expect(m.syncedAt, 'y');
    });

    test('missing keys use defaults', () {
      final m = ParkingSpotModel.fromJson({});
      expect(m.id, '');
      expect(m.name, '');
      expect(m.lat, 0.0);
      expect(m.totalSlots, 0);
      expect(m.lastObservedAt, isNull);
    });

    test('toJson omits null optional fields', () {
      final m = spot('1');
      final j = m.toJson();
      expect(j.containsKey('lastObservedAt'), isFalse);
      expect(j.containsKey('syncedAt'), isFalse);
      expect(j['name'], 'Spot 1');
    });

    test('toJson/fromJson round trip', () {
      final src = ParkingSpotModel.fromJson({
        'id': 'a',
        'parkingSiteId': 's',
        'name': 'N',
        'lat': 1.5,
        'lng': 2.5,
        'totalSlots': 5,
        'availableSlots': 2,
        'occupiedSlots': 3,
        'lastObservedAt': 'x',
      });
      final back = ParkingSpotModel.fromJson(src.toJson());
      expect(back.toJson(), src.toJson());
    });

    test('wrong type throws', () {
      expect(
        () => ParkingSpotModel.fromJson({'totalSlots': '5'}),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => ParkingSpotModel.fromJson({'name': 5}),
        throwsA(isA<TypeError>()),
      );
    });

    test('double slot count (num but not int) throws', () {
      expect(
        () => ParkingSpotModel.fromJson({'totalSlots': 5.5}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('ParkingSpacesResponseModel', () {
    test('parses list and metadata', () {
      final m = ParkingSpacesResponseModel().fromJson({
        'success': true,
        'message': 'ok',
        'timestamp': 't',
        'path': '/p',
        'statusCode': 200,
        'data': [
          {'id': '1', 'name': 'A'},
          {'id': '2', 'name': 'B'},
        ],
      });
      expect(m.success, isTrue);
      expect(m.spots.map((e) => e.id), ['1', '2']);
      expect(m.statusCode, 200);
      expect(m.path, '/p');
    });

    test('missing data and success default', () {
      final m = ParkingSpacesResponseModel().fromJson({});
      expect(m.success, isFalse);
      expect(m.spots, isEmpty);
      expect(m.message, isNull);
    });

    test('toJson omits null metadata', () {
      final out = ParkingSpacesResponseModel(
        success: true,
        spots: [spot('1')],
      ).toJson();
      expect(out['success'], true);
      expect((out['data'] as List), hasLength(1));
      expect(out.containsKey('message'), isFalse);
      expect(out.containsKey('statusCode'), isFalse);
    });

    test('non-list data throws', () {
      expect(
        () => ParkingSpacesResponseModel().fromJson({'data': 'x'}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('ParkingState', () {
    test('defaults to loading', () {
      const s = ParkingState();
      expect(s.isLoading, isTrue);
      expect(s.hasError, isFalse);
      expect(s.spots, isEmpty);
    });

    test('copyWith', () {
      final s = const ParkingState().copyWith(
        isLoading: false,
        hasError: true,
        spots: [spot('1')],
      );
      expect(s.isLoading, isFalse);
      expect(s.hasError, isTrue);
      expect(s.spots, hasLength(1));
      expect(s.copyWith().spots, hasLength(1));
    });
  });

  group('ParkingService', () {
    late MockApiHelper api;
    late ParkingService service;
    setUp(() {
      api = MockApiHelper();
      service = ParkingService(api);
    });

    void stub(Either<Exception, ParkingSpacesResponseModel> r) {
      when(
        () => api.getRequest<ParkingSpacesResponseModel>(
          path: any(named: 'path'),
          create: any(named: 'create'),
        ),
      ).thenAnswer((_) async => r);
    }

    test('success returns spots and uses parking endpoint', () async {
      stub(
        Right(ParkingSpacesResponseModel(success: true, spots: [spot('1')])),
      );
      final res = await service.getParkingSpaces();
      expect(res.getOrElse(() => []), hasLength(1));
      final c = verify(
        () => api.getRequest<ParkingSpacesResponseModel>(
          path: captureAny(named: 'path'),
          create: captureAny(named: 'create'),
        ),
      ).captured;
      expect(c[0], ApiEndpoints.parkingSpaces);
      expect((c[1] as Function)(), isA<ParkingSpacesResponseModel>());
    });

    test('api Left is wrapped in Exception', () async {
      stub(Left(Exception('net')));
      final res = await service.getParkingSpaces();
      final e = res.fold((l) => l, (_) => null);
      expect(e.toString(), contains('Failed to load parking spaces'));
      expect(e.toString(), contains('net'));
    });

    test('success=false becomes Left with message', () async {
      stub(Right(ParkingSpacesResponseModel(success: false, message: 'nope')));
      final res = await service.getParkingSpaces();
      expect(res.fold((l) => l.toString(), (_) => ''), contains('nope'));
    });

    test('success=false without message uses Unknown error', () async {
      stub(Right(ParkingSpacesResponseModel(success: false)));
      final res = await service.getParkingSpaces();
      expect(res.fold((l) => l.toString(), (_) => ''), contains('Unknown'));
    });

    test('thrown error becomes Left', () async {
      when(
        () => api.getRequest<ParkingSpacesResponseModel>(
          path: any(named: 'path'),
          create: any(named: 'create'),
        ),
      ).thenThrow(StateError('crash'));
      final res = await service.getParkingSpaces();
      expect(res.isLeft(), isTrue);
      expect(res.fold((l) => l.toString(), (_) => ''), contains('crash'));
    });
  });

  group('ParkingRepositoryImpl / usecase', () {
    test('repo passes through Right and Left', () async {
      final s = MockParkingService();
      final repo = ParkingRepositoryImpl(s);
      when(
        () => s.getParkingSpaces(),
      ).thenAnswer((_) async => Right([spot('1')]));
      expect((await repo.getParkingSpaces()).getOrElse(() => []), hasLength(1));
      final err = Exception('e');
      when(() => s.getParkingSpaces()).thenAnswer((_) async => Left(err));
      expect(
        await repo.getParkingSpaces(),
        Left<Exception, List<ParkingSpotModel>>(err),
      );
    });

    test('repo wraps thrown errors', () async {
      final s = MockParkingService();
      when(() => s.getParkingSpaces()).thenThrow(StateError('boom'));
      final res = await ParkingRepositoryImpl(s).getParkingSpaces();
      expect(
        res.fold((l) => l.toString(), (_) => ''),
        contains('Repository error'),
      );
    });

    test('usecase delegates to repository', () async {
      final r = MockParkingRepo();
      when(
        () => r.getParkingSpaces(),
      ).thenAnswer((_) async => Right([spot('1')]));
      final res = await GetParkingSpacesUseCase(repository: r)(
        const NoParams(),
      );
      expect(res.getOrElse(() => []), hasLength(1));
      verify(() => r.getParkingSpaces()).called(1);
    });

    test('provider chain resolves from service override', () async {
      final s = MockParkingService();
      when(
        () => s.getParkingSpaces(),
      ).thenAnswer((_) async => Right([spot('9')]));
      final c = makeContainer(
        overrides: [parkingServiceProvider.overrideWithValue(s)],
      );
      final res = await c.read(getParkingSpacesUseCaseProvider)(
        const NoParams(),
      );
      expect(res.getOrElse(() => []).single.id, '9');
    });
  });

  group('ParkingController', () {
    late MockGetParking uc;
    late ProviderContainer c;
    setUp(() {
      uc = MockGetParking();
      c = makeContainer(
        overrides: [getParkingSpacesUseCaseProvider.overrideWithValue(uc)],
      );
      c.listen(parkingControllerProvider, (_, _) {});
    });

    test('initial state is loading', () {
      expect(c.read(parkingControllerProvider).isLoading, isTrue);
    });

    test('loading -> data', () async {
      final completer = Completer<Either<Exception, List<ParkingSpotModel>>>();
      when(() => uc.call(any())).thenAnswer((_) => completer.future);
      final f = c.read(parkingControllerProvider.notifier).loadParkingSpaces();
      expect(c.read(parkingControllerProvider).isLoading, isTrue);
      completer.complete(Right([spot('1'), spot('2')]));
      await f;
      final s = c.read(parkingControllerProvider);
      expect(s.isLoading, isFalse);
      expect(s.hasError, isFalse);
      expect(s.spots, hasLength(2));
    });

    test('loading -> error keeps previous spots', () async {
      when(() => uc.call(any())).thenAnswer((_) async => Right([spot('1')]));
      final n = c.read(parkingControllerProvider.notifier);
      await n.loadParkingSpaces();
      when(() => uc.call(any())).thenAnswer((_) async => Left(Exception('x')));
      await n.refresh();
      final s = c.read(parkingControllerProvider);
      expect(s.hasError, isTrue);
      expect(s.isLoading, isFalse);
      expect(s.spots, hasLength(1));
    });

    test('retry after error clears the error flag', () async {
      when(() => uc.call(any())).thenAnswer((_) async => Left(Exception('x')));
      final n = c.read(parkingControllerProvider.notifier);
      await n.loadParkingSpaces();
      expect(c.read(parkingControllerProvider).hasError, isTrue);
      when(() => uc.call(any())).thenAnswer((_) async => Right([]));
      await n.refresh();
      final s = c.read(parkingControllerProvider);
      expect(s.hasError, isFalse);
      expect(s.spots, isEmpty);
    });
  });
}
