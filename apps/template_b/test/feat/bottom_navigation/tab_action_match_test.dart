import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/bottom_navigation/model/response_model/bottom_navigation_config_response_model.dart';
import 'package:template_b/feat/bottom_navigation/utils/tab_action_match.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

BottomNavItemModel _tab(String slug, Map<String, dynamic> action) =>
    BottomNavItemModel().fromJson({'slug': slug, 'action': action});

ActionResponseModel _action(Map<String, dynamic> json) =>
    ActionResponseModel().fromJson(json);

Map<String, dynamic> _feature(String target) => {
  'type': 'feature',
  'target': target,
  'config': {'requireLogin': false},
};

Map<String, dynamic> _category(String category) => {
  'type': 'category',
  'target': 'category',
  'config': {'category': category, 'view': 'grid'},
};

void main() {
  // Bottom nav as served by the backend for a sample tenant.
  final hofTabs = [
    _tab('home', _feature('home')),
    _tab('services', _feature('services')),
    _tab('events', _category('events')),
    _tab('favourites', _feature('favourites')),
    _tab('profile', _feature('profile')),
  ];

  group('indexOfTabShowingAction', () {
    test('category quick action for another category opens its own screen', () {
      expect(indexOfTabShowingAction(hofTabs, _action(_category('news'))), -1);
      expect(
        indexOfTabShowingAction(
          hofTabs,
          _action(_category('amtliche-mitteilungen')),
        ),
        -1,
      );
    });

    test('category quick action for the tab category switches to it', () {
      expect(indexOfTabShowingAction(hofTabs, _action(_category('events'))), 2);
    });

    test('picks the category tab for that category, not the first one', () {
      // Dev serves both an Events and a News category tab.
      final tabs = [
        _tab('home', _feature('home')),
        _tab('events', _category('events')),
        _tab('news', _category('news')),
      ];
      expect(indexOfTabShowingAction(tabs, _action(_category('news'))), 2);
    });

    test('category tab without config.category matches by its slug', () {
      final tabs = [
        _tab('events', {'type': 'category', 'target': 'category'}),
      ];
      expect(indexOfTabShowingAction(tabs, _action(_category('events'))), 0);
      expect(indexOfTabShowingAction(tabs, _action(_category('news'))), -1);
    });

    test('category action without a category never matches a tab', () {
      final action = _action({'type': 'category', 'target': 'category'});
      expect(indexOfTabShowingAction(hofTabs, action), -1);
    });

    test('feature action switches to the feature tab with that target', () {
      expect(
        indexOfTabShowingAction(hofTabs, _action(_feature('services'))),
        1,
      );
      expect(
        indexOfTabShowingAction(hofTabs, _action(_feature('favourites'))),
        3,
      );
    });

    test('feature action without a tab opens its own screen', () {
      expect(
        indexOfTabShowingAction(hofTabs, _action(_feature('waste_calendar'))),
        -1,
      );
    });

    test('no tabs loaded means no match', () {
      expect(indexOfTabShowingAction(null, _action(_feature('services'))), -1);
    });
  });
}
