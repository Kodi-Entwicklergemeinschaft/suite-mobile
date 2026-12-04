import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/core/constants/home_screen_constant.dart';
import 'package:template_b/feat/home/data/models/company_profile_model.dart';
import 'package:template_b/feat/home/data/models/get_localities_filter_model.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/home/data/models/home_config_response_model.dart';
import 'package:template_b/feat/home/data/models/update_locality_selection_model.dart';
import 'package:template_b/feat/home/data/models/update_locality_selection_response_model.dart';
import 'package:template_b/feat/home/service/home_service.dart';

import '../../../helpers/home_listing_api.dart';
import '../../../helpers/mocks.dart';

void main() {
  // This build reads this config from the bundled assets/config JSON
  // (also in live mode); covered in test/offline/offline_mode_test.dart.

  late MockApiHelper api;
  late HomeService service;

  setUp(() {
    api = MockApiHelper();
    service = HomeService(apiHelper: api);
  });

  String leftMsg<T>(Either<Exception, T> e) =>
      e.fold((l) => l.toString(), (_) => fail('expected Left'));

  group('getHomeConfig', () {
    test('Left when api throws', () async {
      stubGetThrows<HomeConfigResponseModel>(api, StateError('x'));
      expect(
        leftMsg(await service.getHomeConfig()),
        contains('Failed to load home config'),
      );
    });
  });

  group('getLocalities', () {
    test('marks selected items and forwards params', () async {
      stubGet<LocalityListResponse>(
        api,
        Right(
          LocalityListResponse(
            items: [
              LocalityItem(id: '1', name: 'A'),
              LocalityItem(id: '2', name: 'B'),
            ],
            userSelectedLocalityIds: ['2'],
            meta: const LocalityPaginationMeta(page: 2, hasNextPage: true),
          ),
        ),
      );
      final r = await service.getLocalities(
        GetLocalitiesFilterModel(page: 2, limit: 5),
      );
      final resp = r.getOrElse(() => throw StateError('left'));
      expect(resp.items[0].isSelected, isFalse);
      expect(resp.items[1].isSelected, isTrue);
      expect(resp.items[1].name, 'B');
      expect(resp.userSelectedLocalityIds, ['2']);
      expect(resp.meta.page, 2);
      final c = captureGet<LocalityListResponse>(api);
      expect(c.path, '/api/localities');
      expect(c.params, {'page': 2, 'limit': 5});
    });

    test('Left on error', () async {
      stubGet<LocalityListResponse>(api, Left(Exception('e')));
      expect(
        leftMsg(await service.getLocalities(GetLocalitiesFilterModel())),
        contains('Failed to fetch localities'),
      );
    });

    test('Left on throw', () async {
      stubGetThrows<LocalityListResponse>(api, StateError('x'));
      expect(
        (await service.getLocalities(GetLocalitiesFilterModel())).isLeft(),
        isTrue,
      );
    });
  });

  group('updateLocalitySelection', () {
    test('Right on success and sends body', () async {
      stubPost<UpdateLocalitySelectionResponseModel>(
        api,
        Right(UpdateLocalitySelectionResponseModel(success: true)),
      );
      final r = await service.updateLocalitySelection(
        UpdateLocalitySelectionModel(localities: ['a']),
      );
      expect(r.isRight(), isTrue);
      final c = verify(
        () => api.postRequest<UpdateLocalitySelectionResponseModel>(
          path: captureAny(named: 'path'),
          create: any(named: 'create'),
          cancelToken: any(named: 'cancelToken'),
          body: captureAny(named: 'body'),
          bodyList: any(named: 'bodyList'),
          headers: any(named: 'headers'),
          onReceiveProgress: any(named: 'onReceiveProgress'),
        ),
      ).captured;
      expect(c[0], '/api/localities/selection');
      expect(c[1], {
        'localities': ['a'],
      });
    });

    test('Left when success false/null', () async {
      stubPost<UpdateLocalitySelectionResponseModel>(
        api,
        Right(UpdateLocalitySelectionResponseModel(message: 'bad')),
      );
      final r = await service.updateLocalitySelection(
        UpdateLocalitySelectionModel(localities: []),
      );
      expect(leftMsg(r), contains('bad'));
    });

    test('Left on error', () async {
      stubPost<UpdateLocalitySelectionResponseModel>(api, Left(Exception('e')));
      final r = await service.updateLocalitySelection(
        UpdateLocalitySelectionModel(localities: []),
      );
      expect(leftMsg(r), contains('Failed to update selection'));
    });
  });

  group('getCompanyProfiles', () {
    test('default params -> null params', () async {
      stubGet<CompanyProfileResponseModel>(
        api,
        Right(
          CompanyProfileResponseModel(
            success: true,
            companies: [CompanyProfileModel(id: '1')],
          ),
        ),
      );
      final r = await service.getCompanyProfiles();
      expect(r.getOrElse(() => []).length, 1);
      final c = captureGet<CompanyProfileResponseModel>(api);
      expect(c.path, '/api/business/job-matching/companies/random');
      expect(c.params, isNull);
    });

    test('non-default params forwarded', () async {
      stubGet<CompanyProfileResponseModel>(
        api,
        Right(CompanyProfileResponseModel(success: true)),
      );
      await service.getCompanyProfiles(
        page: 2,
        limit: 5,
        companySize: 's',
        industry: 'i',
        location: 'l',
        sortBy: 'b',
        sortOrder: 'asc',
      );
      expect(captureGet<CompanyProfileResponseModel>(api).params, {
        'page': 2,
        'limit': 5,
        'companySize': 's',
        'industry': 'i',
        'location': 'l',
        'sortBy': 'b',
        'sortOrder': 'asc',
      });
    });

    test('Left on success=false and on error', () async {
      stubGet<CompanyProfileResponseModel>(
        api,
        Right(CompanyProfileResponseModel(message: 'm')),
      );
      expect(leftMsg(await service.getCompanyProfiles()), contains('m'));
      stubGet<CompanyProfileResponseModel>(api, Left(Exception('e')));
      expect(
        leftMsg(await service.getCompanyProfiles()),
        contains('Failed to fetch company profiles'),
      );
    });
  });
}
