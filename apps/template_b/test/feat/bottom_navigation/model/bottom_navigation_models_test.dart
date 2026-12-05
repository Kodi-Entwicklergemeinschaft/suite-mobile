import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/bottom_navigation/model/request_model/bottom_navigation_config_request_model.dart';
import 'package:template_b/feat/bottom_navigation/model/response_model/bottom_navigation_config_response_model.dart';
import 'package:template_b/feat/bottom_navigation/model/ui_model/bottom_nav_bar_model.dart';
import 'package:template_b/feat/bottom_navigation/state/bottom_navigation_state.dart';

void main() {
  group('BottomNavigationConfigResponseModel', () {
    test('parses items, icon alias and nested action', () {
      final m = BottomNavigationConfigResponseModel().fromJson({
        'message': 'ok',
        'statusCode': 200,
        'timestamp': 't',
        'data': [
          {
            'id': '1',
            'slug': 'home',
            'label': 'Home',
            'nickname': 'H',
            'icon': 'http://i',
            'isEnabled': true,
            'action': {'type': 'feature', 'target': 'home'},
          },
          {'id': '2', 'iconUrl': 'http://j', 'icon': 'ignored'},
        ],
      });
      expect(m.statusCode, 200);
      expect(m.data, hasLength(2));
      expect(m.data![0].iconUrl, 'http://i');
      expect(m.data![0].action?.target, 'home');
      expect(m.data![1].iconUrl, 'http://j');
      expect(m.data![1].action, isNull);
    });

    test('empty json yields nulls', () {
      final m = BottomNavigationConfigResponseModel().fromJson({});
      expect(m.data, isNull);
      expect(m.message, isNull);
    });

    test('wrong type throws', () {
      expect(
        () => BottomNavigationConfigResponseModel().fromJson({'data': 'x'}),
        throwsA(isA<TypeError>()),
      );
    });

    test('toJson', () {
      final m = BottomNavigationConfigResponseModel(
        message: 'm',
        data: [BottomNavItemModel(id: '1', slug: 's', isEnabled: false)],
      );
      final j = m.toJson();
      expect(j['message'], 'm');
      expect((j['data'] as List).single['slug'], 's');
      expect((j['data'] as List).single['isEnabled'], false);
    });
  });

  test('request model serialises to empty map', () {
    final r = BottomNavigationConfigRequestModel();
    expect(r.toJson(), isEmpty);
    expect(r.fromJson({'a': 1}), isA<BottomNavigationConfigRequestModel>());
  });

  test('ui models hold values', () {
    final m = BottomNavBarModel(
      items: [NavItemModel(iconUrl: 'u', label: 'l')],
    );
    expect(m.items.single.label, 'l');
    expect(NavItemModel(iconUrl: 'u').label, isNull);
  });

  group('BottomNavigationState', () {
    test('copyWith keeps unspecified values and key', () {
      final s = BottomNavigationState(true, 0, null, const [], null);
      final c = s.copyWith(selectedIndex: 2, isLoading: false);
      expect(c.selectedIndex, 2);
      expect(c.isLoading, false);
      expect(c.indexedStackKey, s.indexedStackKey);
      expect(c.screen, isEmpty);
    });

    test('copyWith replaces key and screens', () {
      final s = BottomNavigationState(true, 0, null, const [], null);
      final k = UniqueKey();
      final c = s.copyWith(indexedStackKey: k, screen: [const SizedBox()]);
      expect(c.indexedStackKey, k);
      expect(c.screen, hasLength(1));
    });

    test('each instance gets a distinct default key', () {
      final a = BottomNavigationState(true, 0, null, const [], null);
      final b = BottomNavigationState(true, 0, null, const [], null);
      expect(a.indexedStackKey, isNot(b.indexedStackKey));
    });
  });
}
