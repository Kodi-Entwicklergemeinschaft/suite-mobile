import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/home_screen_constant.dart';
import 'package:template_b/feat/home/data/models/company_profile_model.dart';
import 'package:template_b/feat/home/data/models/get_localities_filter_model.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/home/data/models/update_locality_selection_model.dart';
import 'package:template_b/feat/home/data/models/update_locality_selection_response_model.dart';
import 'package:template_b/feat/home/data/repositories/home_repository_impl.dart';
import 'package:template_b/feat/home/domain/usecases/get_company_profiles_usecase.dart';
import 'package:template_b/feat/home/domain/usecases/get_home_config_usecase.dart';
import 'package:template_b/feat/home/domain/usecases/get_localities_usecase.dart';
import 'package:template_b/feat/home/domain/usecases/toggle_locality_usecase.dart';
import 'package:template_b/feat/home/service/home_service.dart';

import '../../../../helpers/provider_container.dart';

class MockHomeService extends Mock implements HomeService {}

void main() {
  late MockHomeService service;
  late HomeRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(GetLocalitiesFilterModel());
    registerFallbackValue(UpdateLocalitySelectionModel(localities: []));
  });

  setUp(() {
    service = MockHomeService();
    repo = HomeRepositoryImpl(homeService: service);
  });

  group('HomeRepositoryImpl.getHomeConfig', () {
    test('Right when order non-empty', () async {
      when(() => service.getHomeConfig()).thenAnswer(
        (_) async =>
            Right(HomeConfigModel(order: [HomeScreenConstant.searchBar])),
      );
      expect((await repo.getHomeConfig()).isRight(), isTrue);
    });

    test('Left when order empty', () async {
      when(
        () => service.getHomeConfig(),
      ).thenAnswer((_) async => Right(HomeConfigModel(order: [])));
      final r = await repo.getHomeConfig();
      expect(r.fold((l) => l.toString(), (_) => ''), contains('empty order'));
    });

    test('propagates service Left', () async {
      final e = Exception('x');
      when(() => service.getHomeConfig()).thenAnswer((_) async => Left(e));
      expect(await repo.getHomeConfig(), Left<Exception, HomeConfigModel>(e));
    });

    test('wraps thrown errors', () async {
      when(() => service.getHomeConfig()).thenThrow(StateError('s'));
      final r = await repo.getHomeConfig();
      expect(
        r.fold((l) => l.toString(), (_) => ''),
        contains('Repository error'),
      );
    });
  });

  group('HomeRepositoryImpl others', () {
    test('getLocalities delegates', () async {
      final resp = LocalityListResponse();
      when(
        () => service.getLocalities(any()),
      ).thenAnswer((_) async => Right(resp));
      final f = GetLocalitiesFilterModel(page: 2);
      final r = await repo.getLocalities(f);
      expect(r.getOrElse(() => throw StateError('')), same(resp));
      verify(() => service.getLocalities(f)).called(1);
    });

    test('getLocalities wraps throw', () async {
      when(() => service.getLocalities(any())).thenThrow(StateError('s'));
      expect(
        (await repo.getLocalities(GetLocalitiesFilterModel())).isLeft(),
        isTrue,
      );
    });

    test('updateLocalitySelection delegates and propagates Left', () async {
      when(
        () => service.updateLocalitySelection(any()),
      ).thenAnswer((_) async => Left(Exception('e')));
      final r = await repo.updateLocalitySelection(
        UpdateLocalitySelectionModel(localities: ['a']),
      );
      expect(r.isLeft(), isTrue);
    });

    test('getCompanyProfiles forwards page and limit only', () async {
      when(
        () => service.getCompanyProfiles(
          page: any(named: 'page'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((_) async => Right([CompanyProfileModel(id: '1')]));
      final r = await repo.getCompanyProfiles(page: 3, limit: 7);
      expect(r.getOrElse(() => []).length, 1);
      verify(() => service.getCompanyProfiles(page: 3, limit: 7)).called(1);
    });
  });

  group('use cases via providers', () {
    late ProviderContainer h;
    setUp(() {
      h = makeContainer(
        overrides: [homeServiceProvider.overrideWithValue(service)],
      );
    });

    test('GetHomeConfigUseCase', () async {
      when(() => service.getHomeConfig()).thenAnswer(
        (_) async =>
            Right(HomeConfigModel(order: [HomeScreenConstant.partners])),
      );
      final r = await h.read(getHomeConfigUseCaseProvider).call(NoParams());
      expect(r.isRight(), isTrue);
    });

    test('GetLocalitiesUseCase passes filter', () async {
      when(
        () => service.getLocalities(any()),
      ).thenAnswer((_) async => Right(LocalityListResponse()));
      final f = GetLocalitiesFilterModel(search: 's');
      await h
          .read(getLocalitiesUseCaseProvider)
          .call(GetLocalitiesParams(filter: f));
      verify(() => service.getLocalities(f)).called(1);
    });

    test('ToggleLocalityUseCase builds request model', () async {
      when(() => service.updateLocalitySelection(any())).thenAnswer(
        (_) async => Right(UpdateLocalitySelectionResponseModel(success: true)),
      );
      await h
          .read(toggleLocalityUseCaseProvider)
          .call(ToggleLocalityParams(localityIds: ['a', 'b']));
      final m =
          verify(
                () => service.updateLocalitySelection(captureAny()),
              ).captured.single
              as UpdateLocalitySelectionModel;
      expect(m.localities, ['a', 'b']);
    });

    test('GetCompanyProfilesUseCase', () async {
      when(
        () => service.getCompanyProfiles(
          page: any(named: 'page'),
          limit: any(named: 'limit'),
        ),
      ).thenAnswer((_) async => const Right(<CompanyProfileModel>[]));
      await h
          .read(getCompanyProfilesUseCaseProvider)
          .call(GetCompanyProfilesParams(page: 2, limit: 4));
      verify(() => service.getCompanyProfiles(page: 2, limit: 4)).called(1);
      expect(GetCompanyProfilesParams().page, 1);
      expect(GetCompanyProfilesParams().limit, 10);
    });
  });
}
