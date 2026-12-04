import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/services/controller/locality_filter_draft_controller.dart';
import 'package:template_b/feat/services/controller/service_screen_controller.dart';
import 'package:template_b/feat/services/data/repo_impl/service_repo_impl.dart';
import 'package:template_b/feat/services/data/service/service.dart';
import 'package:template_b/feat/services/domain/repository/service_repo.dart';
import 'package:template_b/feat/services/domain/use_case/service_usecase.dart';
import 'package:template_b/feat/services/model/request/get_service_config_request_model.dart';
import 'package:template_b/feat/services/model/response/get_service_config_response_model.dart';
import 'package:template_b/feat/services/state/service_screen_state.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';
import 'package:template_b/feat/home/state/home_state.dart';

import '../../helpers/mocks.dart';
import '../../helpers/provider_container.dart';
import '../../helpers/small_features_fakes.dart';

class MockService extends Mock implements Service {}

class MockServiceRepo extends Mock implements ServiceRepo {}

class MockServiceUsecase extends Mock implements ServiceUsecase {}

GetServiceConfigResponseModel response({
  List<String> ids = const [],
  bool? hasNext,
  bool? locality,
}) => GetServiceConfigResponseModel(
  success: true,
  data: ServiceConfigDataModel(
    items: ids.map((i) => ServiceResponseModel(id: i, label: 'L$i')).toList(),
    meta: ServiceConfigMetaModel(hasNextPage: hasNext),
    config: locality == null
        ? null
        : ServiceConfigModel(
            filters: ServiceConfigFiltersModel(localityEnabled: locality),
          ),
  ),
);

void main() {
  // This build reads this config from the bundled assets/config JSON
  // (also in live mode); covered in test/offline/offline_mode_test.dart.

  setUpAll(() {
    registerFallbackValue(GetServiceConfigRequestModel());
  });

  group('GetServiceConfigRequestModel', () {
    test('defaults: only resolveUserLocality is sent', () {
      expect(GetServiceConfigRequestModel().toJson(), {
        'resolveUserLocality': 'true',
      });
    });

    test('all params are stringified', () {
      final m = GetServiceConfigRequestModel(
        page: 2,
        limit: 10,
        enabled: true,
        includeChildren: false,
        search: 'abc',
        resolveUserLocality: false,
      );
      expect(m.toJson(), {
        'page': '2',
        'limit': '10',
        'enabled': 'true',
        'includeChildren': 'false',
        'search': 'abc',
        'resolveUserLocality': 'false',
        'searchMode': 'flat',
      });
    });

    test('searchMode is flat only for a non-empty search', () {
      expect(GetServiceConfigRequestModel(search: '').searchMode, isNull);
      expect(GetServiceConfigRequestModel().searchMode, isNull);
      expect(GetServiceConfigRequestModel(search: 'x').searchMode, 'flat');
    });

    test('explicit searchMode wins', () {
      final m = GetServiceConfigRequestModel(search: 'x', searchMode: 'tree');
      expect(m.searchMode, 'tree');
      expect(m.toJson()['searchMode'], 'tree');
    });

    test('fromJson populates fields and returns itself', () {
      final m = GetServiceConfigRequestModel();
      final r = m.fromJson({
        'page': 3,
        'limit': 5,
        'enabled': true,
        'includeChildren': true,
        'search': 's',
      });
      expect(r, same(m));
      expect(m.page, 3);
      expect(m.limit, 5);
      expect(m.enabled, true);
      expect(m.includeChildren, true);
      expect(m.search, 's');
    });
  });

  group('GetServiceConfigResponseModel', () {
    final json = {
      'success': true,
      'message': 'ok',
      'timestamp': 't',
      'data': {
        'items': [
          {'id': '1', 'label': 'One'},
          {'id': '2', 'label': 'Two'},
        ],
        'meta': {
          'page': 1,
          'limit': 20,
          'total': 2,
          'totalPages': 1,
          'hasNextPage': false,
          'hasPreviousPage': false,
        },
        'config': {
          'filters': {
            'locality': {'enabled': true},
          },
        },
      },
    };

    test('parses everything', () {
      final m = GetServiceConfigResponseModel().fromJson(json);
      expect(m.success, true);
      expect(m.message, 'ok');
      expect(m.timestamp, 't');
      expect(m.data!.items, hasLength(2));
      expect(m.data!.items!.first.label, 'One');
      expect(m.data!.meta!.total, 2);
      expect(m.data!.meta!.hasNextPage, false);
      expect(m.data!.config!.filters!.localityEnabled, true);
    });

    test('toJson of parsed model contains meta and config', () {
      final out = GetServiceConfigResponseModel().fromJson(json).toJson();
      final data = out['data'] as Map;
      expect((data['meta'] as Map)['limit'], 20);
      expect(((data['config'] as Map)['filters'] as Map)['locality'], {
        'enabled': true,
      });
      expect((data['items'] as List), hasLength(2));
    });

    test('empty json gives null data', () {
      final m = GetServiceConfigResponseModel().fromJson({});
      expect(m.success, isNull);
      expect(m.data, isNull);
      expect(m.toJson()['data'], isNull);
    });

    test('data without items/meta/config', () {
      final m = GetServiceConfigResponseModel().fromJson({
        'data': <String, dynamic>{},
      });
      expect(m.data!.items, isNull);
      expect(m.data!.meta, isNull);
      expect(m.data!.config, isNull);
    });

    test('locality filter defaults to false when absent or not true', () {
      expect(ServiceConfigFiltersModel().fromJson({}).localityEnabled, isFalse);
      expect(
        ServiceConfigFiltersModel().fromJson({
          'locality': {'enabled': 'true'},
        }).localityEnabled,
        isFalse,
      );
      expect(
        ServiceConfigFiltersModel().fromJson({
          'locality': {'enabled': true},
        }).localityEnabled,
        isTrue,
      );
    });

    test('empty config.filters is parsed', () {
      final c = ServiceConfigModel().fromJson({'filters': <String, dynamic>{}});
      expect(c.filters!.localityEnabled, isFalse);
      expect(ServiceConfigModel().fromJson({}).filters, isNull);
    });

    test('wrong types throw', () {
      expect(
        () => GetServiceConfigResponseModel().fromJson({'data': 'x'}),
        throwsA(anything),
      );
      expect(
        () => ServiceConfigMetaModel().fromJson({'page': 'x'}),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => ServiceConfigDataModel().fromJson({'items': 5}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('ServiceScreenState', () {
    test('defaults', () {
      final s = ServiceScreenState(true, [], 1);
      expect(s.hasNextPage, isTrue);
      expect(s.showLocalityFilter, isFalse);
    });

    test('copyWith updates and preserves', () {
      final s = ServiceScreenState(true, [], 1, showLocalityFilter: true);
      final c = s.copyWith(isLoading: false, pageNumber: 3, hasNextPage: false);
      expect(c.isLoading, isFalse);
      expect(c.pageNumber, 3);
      expect(c.hasNextPage, isFalse);
      expect(c.showLocalityFilter, isTrue);
    });
  });

  group('Service', () {
    late MockApiHelper api;
    late Service service;
    setUp(() {
      api = MockApiHelper();
      service = Service(apiHelper: api);
    });
  });

  group('ServiceRepoImpl / ServiceUsecase', () {
    final req = GetServiceConfigRequestModel(page: 1);

    test('repo delegates', () async {
      final s = MockService();
      final repo = ServiceRepoImpl(service: s);
      final ok = response();
      when(() => s.getServiceConfig(any())).thenAnswer((_) async => Right(ok));
      expect(
        (await repo.getServiceConfig(req)).getOrElse(() => throw 'x'),
        same(ok),
      );
      final err = Exception('e');
      when(() => s.getServiceConfig(any())).thenAnswer((_) async => Left(err));
      expect(
        await repo.getServiceConfig(req),
        Left<Exception, GetServiceConfigResponseModel>(err),
      );
    });

    test('usecase delegates', () async {
      final r = MockServiceRepo();
      final uc = ServiceUsecase(serviceRepo: r);
      final ok = response();
      when(() => r.getServiceConfig(req)).thenAnswer((_) async => Right(ok));
      expect((await uc(req)).getOrElse(() => throw 'x'), same(ok));
      final err = Exception('e');
      when(() => r.getServiceConfig(req)).thenAnswer((_) async => Left(err));
      expect(
        await uc(req),
        Left<Exception, GetServiceConfigResponseModel>(err),
      );
    });

    test('provider chain resolves', () async {
      final s = MockService();
      when(
        () => s.getServiceConfig(any()),
      ).thenAnswer((_) async => Right(response(ids: ['a'])));
      final c = makeContainer(
        overrides: [serviceProvider.overrideWithValue(s)],
      );
      final r = await c.read(serviceUsecaseProvider)(req);
      expect(r.getOrElse(() => throw 'x').data!.items, hasLength(1));
    });
  });

  group('ServiceScreenController', () {
    late MockServiceUsecase uc;
    late ProviderContainer c;

    setUp(() {
      uc = MockServiceUsecase();
      c = makeContainer(
        overrides: [serviceUsecaseProvider.overrideWithValue(uc)],
      );
      c.listen(serviceScreenProvider, (_, _) {});
    });

    ServiceScreenController n() => c.read(serviceScreenProvider.notifier);
    ServiceScreenState s() => c.read(serviceScreenProvider);

    test('initial state', () {
      expect(s().isLoading, isTrue);
      expect(s().services, isEmpty);
      expect(s().pageNumber, 1);
      expect(s().hasNextPage, isTrue);
    });

    test('page 1 loading -> data', () async {
      final completer =
          Completer<Either<Exception, GetServiceConfigResponseModel>>();
      when(() => uc.call(any())).thenAnswer((_) => completer.future);
      final f = n().getServiceConfig(pageNumer: 1);
      expect(s().isLoading, isTrue);
      completer.complete(
        Right(response(ids: ['a', 'b'], hasNext: true, locality: true)),
      );
      await f;
      expect(s().isLoading, isFalse);
      expect(s().services.map((e) => e.id), ['a', 'b']);
      expect(s().pageNumber, 2);
      expect(s().hasNextPage, isTrue);
      expect(s().showLocalityFilter, isTrue);
    });

    test('request carries page and search', () async {
      when(() => uc.call(any())).thenAnswer((_) async => Right(response()));
      await n().getServiceConfig(pageNumer: 3, searchValue: 'bus');
      final req =
          verify(() => uc.call(captureAny())).captured.single
              as GetServiceConfigRequestModel;
      expect(req.page, 3);
      expect(req.search, 'bus');
      expect(req.searchMode, 'flat');
    });

    test('last page keeps page number and clears hasNextPage', () async {
      when(
        () => uc.call(any()),
      ).thenAnswer((_) async => Right(response(ids: ['a'], hasNext: false)));
      await n().getServiceConfig(pageNumer: 1);
      expect(s().pageNumber, 1);
      expect(s().hasNextPage, isFalse);
    });

    test('page > 1 appends', () async {
      when(
        () => uc.call(any()),
      ).thenAnswer((_) async => Right(response(ids: ['a'], hasNext: true)));
      await n().getServiceConfig(pageNumer: 1);
      when(
        () => uc.call(any()),
      ).thenAnswer((_) async => Right(response(ids: ['b'], hasNext: false)));
      await n().getServiceConfig(pageNumer: 2);
      expect(s().services.map((e) => e.id), ['a', 'b']);
      expect(s().hasNextPage, isFalse);
    });

    test('page 1 again replaces list', () async {
      when(
        () => uc.call(any()),
      ).thenAnswer((_) async => Right(response(ids: ['a', 'b'])));
      await n().getServiceConfig(pageNumer: 1);
      when(
        () => uc.call(any()),
      ).thenAnswer((_) async => Right(response(ids: ['c'])));
      await n().getServiceConfig(pageNumer: 1, searchValue: 'c');
      expect(s().services.map((e) => e.id), ['c']);
    });

    test('null data results in empty list and no locality filter', () async {
      when(
        () => uc.call(any()),
      ).thenAnswer((_) async => Right(GetServiceConfigResponseModel()));
      await n().getServiceConfig(pageNumer: 1);
      expect(s().services, isEmpty);
      expect(s().hasNextPage, isFalse);
      expect(s().showLocalityFilter, isFalse);
    });

    test('Left leaves state untouched but stops loading', () async {
      when(() => uc.call(any())).thenAnswer((_) async => Left(Exception('x')));
      await n().getServiceConfig(pageNumer: 1);
      expect(s().isLoading, isFalse);
      expect(s().services, isEmpty);
    });

    test('thrown usecase error stops loading', () async {
      when(() => uc.call(any())).thenThrow(StateError('boom'));
      await n().getServiceConfig(pageNumer: 1);
      expect(s().isLoading, isFalse);
    });
  });

  group('LocalityFilterDraftNotifier', () {
    ProviderContainer build(Set<String> selected) {
      final c = makeContainer(
        overrides: [
          homeProvider.overrideWith(
            () => FakeHomeNotifier(HomeState(selectedLocalityIds: selected)),
          ),
        ],
      );
      c.listen(localityFilterDraftProvider, (_, _) {});
      return c;
    }

    test('seeds from home selection and is a copy', () {
      final c = build({'a', 'b'});
      expect(c.read(localityFilterDraftProvider), {'a', 'b'});
    });

    test('toggle adds and removes', () {
      final c = build({});
      final n = c.read(localityFilterDraftProvider.notifier);
      expect(n.toggle('a', 3), isTrue);
      expect(n.toggle('b', 3), isTrue);
      expect(c.read(localityFilterDraftProvider), {'a', 'b'});
      expect(n.toggle('a', 3), isTrue);
      expect(c.read(localityFilterDraftProvider), {'b'});
    });

    test('cap reached returns false and leaves state', () {
      final c = build({'a', 'b'});
      final n = c.read(localityFilterDraftProvider.notifier);
      expect(n.toggle('c', 2), isFalse);
      expect(c.read(localityFilterDraftProvider), {'a', 'b'});
    });

    test('deselect still works when at cap', () {
      final c = build({'a', 'b'});
      final n = c.read(localityFilterDraftProvider.notifier);
      expect(n.toggle('a', 2), isTrue);
      expect(c.read(localityFilterDraftProvider), {'b'});
    });

    test('max == 1 behaves as single select', () {
      final c = build({'a'});
      final n = c.read(localityFilterDraftProvider.notifier);
      expect(n.toggle('b', 1), isTrue);
      expect(c.read(localityFilterDraftProvider), {'b'});
      expect(n.toggle('b', 1), isTrue);
      expect(c.read(localityFilterDraftProvider), isEmpty);
    });

    test('reset empties the draft', () {
      final c = build({'a', 'b'});
      c.read(localityFilterDraftProvider.notifier).reset();
      expect(c.read(localityFilterDraftProvider), isEmpty);
    });

    test('edits do not leak into home state', () {
      final c = build({'a'});
      c.read(localityFilterDraftProvider.notifier).toggle('b', 3);
      expect(c.read(homeProvider).selectedLocalityIds, {'a'});
    });
  });
}
