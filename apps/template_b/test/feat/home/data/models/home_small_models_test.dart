import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/constants/home_screen_constant.dart';
import 'package:template_b/feat/home/data/models/company_profile_model.dart';
import 'package:template_b/feat/home/data/models/get_localities_filter_model.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/home/data/models/home_config_response_model.dart';
import 'package:template_b/feat/home/data/models/update_locality_selection_model.dart';
import 'package:template_b/feat/home/data/models/update_locality_selection_response_model.dart';

void main() {
  group('HomeScreenConstant', () {
    test('fromValue', () {
      expect(
        HomeScreenConstant.fromValue('partners'),
        HomeScreenConstant.partners,
      );
      expect(HomeScreenConstant.fromValue('nope'), isNull);
      expect(HomeScreenConstant.fromValue(null), isNull);
    });
  });

  group('CompanyProfileModel', () {
    test('fromJson/toJson', () {
      final m = CompanyProfileModel.fromJson({
        'id': '1',
        'name': 'N',
        'image': 'i',
        'companyProfileUrl': 'u',
      });
      expect(m.toJson(), {
        'id': '1',
        'name': 'N',
        'image': 'i',
        'companyProfileUrl': 'u',
      });
    });

    test('nullable fields', () {
      final m = CompanyProfileModel.fromJson({'id': '1'});
      expect(m.name, isNull);
    });

    test('missing id throws', () {
      expect(() => CompanyProfileModel.fromJson({}), throwsA(isA<TypeError>()));
    });
  });

  group('CompanyProfileResponseModel', () {
    test('parses list', () {
      final r = CompanyProfileResponseModel().fromJson({
        'success': true,
        'data': [
          {'id': 'a'},
          {'id': 'b'},
        ],
        'message': 'ok',
      });
      expect(r.success, isTrue);
      expect(r.companies.map((e) => e.id), ['a', 'b']);
      expect(r.message, 'ok');
    });

    test('defaults', () {
      final r = CompanyProfileResponseModel().fromJson({});
      expect(r.success, isFalse);
      expect(r.companies, isEmpty);
    });
  });

  group('GetLocalitiesFilterModel', () {
    test('toQueryParams omits defaults', () {
      expect(GetLocalitiesFilterModel().toQueryParams(), isEmpty);
      expect(
        GetLocalitiesFilterModel(page: 1, search: '').toQueryParams(),
        isEmpty,
      );
    });

    test('toQueryParams includes set values', () {
      final p = GetLocalitiesFilterModel(
        isActive: false,
        search: 'abc',
        page: 3,
        limit: 20,
      ).toQueryParams();
      expect(p, {'isActive': false, 'search': 'abc', 'page': 3, 'limit': 20});
    });

    test('toJson/fromJson', () {
      final m = GetLocalitiesFilterModel(page: 1, limit: 5);
      expect(m.toJson(), {'page': 1, 'limit': 5});
      final back = GetLocalitiesFilterModel().fromJson({
        'isActive': true,
        'search': 's',
        'page': 2,
        'limit': 4,
      });
      expect(back.search, 's');
      expect(back.page, 2);
    });
  });

  group('UpdateLocalitySelection models', () {
    test('request toJson/fromJson', () {
      final m = UpdateLocalitySelectionModel(localities: ['a', 'b']);
      expect(m.toJson(), {
        'localities': ['a', 'b'],
      });
      expect(
        m.fromJson({
          'localities': ['x'],
        }).localities,
        ['x'],
      );
      expect(m.fromJson({}).localities, isEmpty);
    });

    test('response fromJson/toJson/copyWith', () {
      final r = UpdateLocalitySelectionResponseModel().fromJson({
        'success': true,
        'message': 'm',
        'timestamp': 't',
        'path': 'p',
        'statusCode': 200,
      });
      expect(r.success, isTrue);
      expect(r.toJson()['statusCode'], 200);
      final c = r.copyWith(message: 'new');
      expect(c.message, 'new');
      expect(c.success, isTrue);
      expect(
        UpdateLocalitySelectionResponseModel().fromJson({}).success,
        isNull,
      );
    });
  });

  group('HomeConfigResponseModel', () {
    test('extracts home config from data.home', () {
      final r = HomeConfigResponseModel().fromJson({
        'success': true,
        'message': 'm',
        'statusCode': 200,
        'data': {
          'home': [
            {'slug': 'search_bar'},
          ],
        },
      });
      expect(r.success, isTrue);
      expect(r.homeConfig!.order, [HomeScreenConstant.searchBar]);
      expect(r.statusCode, 200);
    });

    test('missing data gives null config', () {
      final r = HomeConfigResponseModel().fromJson({'success': true});
      expect(r.homeConfig, isNull);
    });

    test('toJson includes data only with config', () {
      expect(HomeConfigResponseModel().toJson(), {'success': false});
      final r = HomeConfigResponseModel(
        success: true,
        message: 'x',
        homeConfig: HomeConfigModel(
          order: [HomeScreenConstant.searchBar],
          searchBar: SearchBarConfig(),
        ),
      );
      final j = r.toJson();
      expect((j['data'] as Map)['home'], isA<List>());
      expect(j['message'], 'x');
    });
  });
}
