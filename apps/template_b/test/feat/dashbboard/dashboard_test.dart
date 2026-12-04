import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/feat/dashbboard/controller/dashboard_controller.dart';
import 'package:template_b/feat/dashbboard/data/repo_impl/dashboard_repo_impl.dart';
import 'package:template_b/feat/dashbboard/data/service/dashboard_service.dart';
import 'package:template_b/feat/dashbboard/domain/repo/dashboard_repo.dart';
import 'package:template_b/feat/dashbboard/domain/usecase/dashboard_usecase.dart';
import 'package:template_b/feat/dashbboard/model/dashboard_card_params.dart';
import 'package:template_b/feat/dashbboard/model/request/dashboard_config_request_model.dart';
import 'package:template_b/feat/dashbboard/model/response/dashboard_config_response_model.dart';
import 'package:template_b/feat/dashbboard/state/dashboard_screen_state.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

import '../../helpers/mocks.dart';
import '../../helpers/provider_container.dart';

class MockDashboardService extends Mock implements DashboardService {}

class MockDashboardRepo extends Mock implements DashboardRepo {}

class MockDashboardUsecase extends Mock implements DashboardUsecase {}

class _OtherModel implements BaseModel<_OtherModel> {
  @override
  _OtherModel fromJson(Map<String, dynamic> json) => this;
  @override
  Map<String, dynamic> toJson() => {};
}

void main() {
  // This build reads this config from the bundled assets/config JSON
  // (also in live mode); covered in test/offline/offline_mode_test.dart.

  setUpAll(() {
    registerFallbackValue(DashboardConfigRequestModel());
  });

  group('DashboardConfigRequestModel', () {
    test('toJson is empty and fromJson returns a new instance', () {
      final m = DashboardConfigRequestModel();
      expect(m.toJson(), isEmpty);
      expect(m.fromJson({'x': 1}), isA<DashboardConfigRequestModel>());
    });
  });

  group('DashboardConfigResponseModel', () {
    test('parses dashboard items', () {
      final m = DashboardConfigResponseModel().fromJson({
        'data': {
          'dashboard': [
            {'id': '1', 'label': 'One', 'slug': 'one'},
            {'id': '2', 'label': 'Two'},
          ],
        },
      });
      expect(m.serviceResponseModelList, hasLength(2));
      expect(m.serviceResponseModelList.first.label, 'One');
    });

    test('null or missing dashboard list yields empty list', () {
      expect(
        DashboardConfigResponseModel().fromJson({
          'data': {},
        }).serviceResponseModelList,
        isEmpty,
      );
      expect(
        DashboardConfigResponseModel().fromJson({
          'data': {'dashboard': null},
        }).serviceResponseModelList,
        isEmpty,
      );
    });

    test('empty list', () {
      expect(
        DashboardConfigResponseModel().fromJson({
          'data': {'dashboard': []},
        }).serviceResponseModelList,
        isEmpty,
      );
    });

    test('missing "data" key throws (current behaviour)', () {
      // Possible bug: json['data']['dashboard'] is not null-safe.
      expect(
        () => DashboardConfigResponseModel().fromJson({}),
        throwsA(isA<NoSuchMethodError>()),
      );
    });

    test('toJson serialises list', () {
      final m = DashboardConfigResponseModel(
        serviceResponseModelList: [ServiceResponseModel(id: 'a', label: 'A')],
      );
      final out = m.toJson();
      expect((out['dashboard'] as List).single['id'], 'a');
    });

    test('default list is empty', () {
      expect(DashboardConfigResponseModel().serviceResponseModelList, isEmpty);
    });
  });

  test('DashboardScreenState copyWith', () {
    final s = DashboardScreenState(true, []);
    final list = [ServiceResponseModel(id: '1')];
    final c = s.copyWith(isLoading: false, serviceResponseModelList: list);
    expect(c.isLoading, isFalse);
    expect(c.serviceResponseModelList, same(list));
    expect(s.copyWith().isLoading, isTrue);
  });

  test('DashboardCardParams stores values', () {
    var tapped = false;
    final p = DashboardCardParams(
      imagePath: 'a.png',
      text: 't',
      color: Colors.red,
      onTap: () => tapped = true,
    );
    p.onTap();
    expect(tapped, isTrue);
    expect(p.imagePath, 'a.png');
    expect(p.text, 't');
    expect(p.color, Colors.red);
    expect(
      DashboardCardParams(imagePath: '', text: '', onTap: () {}).color,
      isNull,
    );
  });

  group('DashboardService', () {
    late MockApiHelper api;
    late DashboardService service;
    setUp(() {
      api = MockApiHelper();
      service = DashboardService(apiHelper: api);
    });
  });

  group('DashboardRepoImpl / DashboardUsecase', () {
    test('repo delegates', () async {
      final s = MockDashboardService();
      final repo = DashboardRepoImpl(dashboardService: s);
      final ok = DashboardConfigResponseModel();
      when(
        () => s.getDashBoardConfig(any()),
      ).thenAnswer((_) async => Right(ok));
      expect(
        (await repo.getDashboardConfig(
          DashboardConfigRequestModel(),
        )).getOrElse(() => throw 'x'),
        same(ok),
      );
      final err = Exception('e');
      when(
        () => s.getDashBoardConfig(any()),
      ).thenAnswer((_) async => Left(err));
      expect(
        await repo.getDashboardConfig(DashboardConfigRequestModel()),
        Left<Exception, BaseModel>(err),
      );
    });

    test('usecase delegates', () async {
      final r = MockDashboardRepo();
      final uc = DashboardUsecase(dashboardRepo: r);
      final ok = DashboardConfigResponseModel();
      when(
        () => r.getDashboardConfig(any()),
      ).thenAnswer((_) async => Right(ok));
      expect(
        (await uc(DashboardConfigRequestModel())).getOrElse(() => throw 'x'),
        same(ok),
      );
      final err = Exception('e');
      when(
        () => r.getDashboardConfig(any()),
      ).thenAnswer((_) async => Left(err));
      expect(
        await uc(DashboardConfigRequestModel()),
        Left<Exception, BaseModel>(err),
      );
    });

    test('provider wiring', () async {
      final s = MockDashboardService();
      final ok = DashboardConfigResponseModel();
      when(
        () => s.getDashBoardConfig(any()),
      ).thenAnswer((_) async => Right(ok));
      final c = makeContainer(
        overrides: [dashboardServiceProvider.overrideWithValue(s)],
      );
      final r = await c.read(dashboardUseCaseProvider)(
        DashboardConfigRequestModel(),
      );
      expect(r.getOrElse(() => throw 'x'), same(ok));
    });
  });

  group('DashboardController', () {
    late MockDashboardUsecase uc;
    late ProviderContainer c;
    setUp(() {
      uc = MockDashboardUsecase();
      c = makeContainer(
        overrides: [dashboardUseCaseProvider.overrideWithValue(uc)],
      );
    });

    test('initial state is loading with empty list', () {
      final s = c.read(dashboardControllerProvider);
      expect(s.isLoading, isTrue);
      expect(s.serviceResponseModelList, isEmpty);
    });

    test('loading -> data', () async {
      final completer = Completer<Either<Exception, BaseModel>>();
      when(() => uc.call(any())).thenAnswer((_) => completer.future);
      c.listen(dashboardControllerProvider, (_, _) {});
      final f = c
          .read(dashboardControllerProvider.notifier)
          .getDashboardConfig();
      expect(c.read(dashboardControllerProvider).isLoading, isTrue);
      completer.complete(
        Right(
          DashboardConfigResponseModel(
            serviceResponseModelList: [ServiceResponseModel(id: '1')],
          ),
        ),
      );
      await f;
      final s = c.read(dashboardControllerProvider);
      expect(s.isLoading, isFalse);
      expect(s.serviceResponseModelList.single.id, '1');
    });

    test('Left keeps list empty and stops loading', () async {
      when(() => uc.call(any())).thenAnswer((_) async => Left(Exception('x')));
      c.listen(dashboardControllerProvider, (_, _) {});
      await c.read(dashboardControllerProvider.notifier).getDashboardConfig();
      final s = c.read(dashboardControllerProvider);
      expect(s.isLoading, isFalse);
      expect(s.serviceResponseModelList, isEmpty);
    });

    test('wrong model type is swallowed, loading cleared', () async {
      when(() => uc.call(any())).thenAnswer((_) async => Right(_OtherModel()));
      c.listen(dashboardControllerProvider, (_, _) {});
      await c.read(dashboardControllerProvider.notifier).getDashboardConfig();
      expect(c.read(dashboardControllerProvider).isLoading, isFalse);
      expect(
        c.read(dashboardControllerProvider).serviceResponseModelList,
        isEmpty,
      );
    });

    test('thrown usecase error is swallowed, loading cleared', () async {
      when(() => uc.call(any())).thenThrow(StateError('x'));
      c.listen(dashboardControllerProvider, (_, _) {});
      await c.read(dashboardControllerProvider.notifier).getDashboardConfig();
      expect(c.read(dashboardControllerProvider).isLoading, isFalse);
    });
  });
}

class _ParamsModel implements BaseModel<_ParamsModel> {
  _ParamsModel(this.map);
  final Map<String, dynamic> map;
  @override
  _ParamsModel fromJson(Map<String, dynamic> json) => this;
  @override
  Map<String, dynamic> toJson() => map;
}
