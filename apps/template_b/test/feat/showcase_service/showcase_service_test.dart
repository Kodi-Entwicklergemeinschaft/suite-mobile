import 'package:common_components/common_components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/showcase_service/data/model/showcase_service_model.dart';
import 'package:template_b/feat/showcase_service/routes/showcase_service_routes.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

void main() {
  group('ShowcaseServiceModel.fromAction', () {
    test('maps app_links action', () {
      final action = ActionResponseModel().fromJson({
        'type': 'showcase',
        'mode': 'app_links',
        'appStore': {'url': 'a', 'label': 'App Store'},
        'playStore': {'url': 'p', 'label': 'Play'},
      });
      final m = ShowcaseServiceModel.fromAction(
        id: '1',
        title: 'T',
        image: 'img',
        description: 'd',
        action: action,
      );
      expect(m.id, '1');
      expect(m.title, 'T');
      expect(m.image, 'img');
      expect(m.description, 'd');
      expect(m.mode, ShowcaseMode.appLinks);
      expect(m.accordions, isEmpty);
      expect(m.appStore?.url, 'a');
      expect(m.playStore?.label, 'Play');
    });

    test('maps accordion action', () {
      final action = ActionResponseModel().fromJson({
        'type': 'showcase',
        'mode': 'accordion',
        'accordions': [
          {
            'title': 'S1',
            'items': [
              {'heading': 'H', 'description': 'D'},
            ],
          },
        ],
      });
      final m = ShowcaseServiceModel.fromAction(
        id: '1',
        title: 'T',
        action: action,
      );
      expect(m.mode, ShowcaseMode.accordion);
      expect(m.accordions.single.title, 'S1');
      expect(m.accordions.single.items.single.heading, 'H');
      expect(m.appStore, isNull);
      expect(m.playStore, isNull);
      expect(m.image, isNull);
      expect(m.description, isNull);
    });

    test('unknown or missing mode becomes null', () {
      final unknown = ShowcaseServiceModel.fromAction(
        id: '1',
        title: 'T',
        action: ActionResponseModel(mode: 'weird'),
      );
      expect(unknown.mode, isNull);
      final missing = ShowcaseServiceModel.fromAction(
        id: '1',
        title: 'T',
        action: ActionResponseModel(),
      );
      expect(missing.mode, isNull);
      expect(missing.accordions, isEmpty);
    });
  });

  group('ShowcaseMode', () {
    test('fromValue', () {
      expect(ShowcaseMode.fromValue('accordion'), ShowcaseMode.accordion);
      expect(ShowcaseMode.fromValue('app_links'), ShowcaseMode.appLinks);
      expect(ShowcaseMode.fromValue(null), isNull);
      expect(ShowcaseMode.fromValue(''), isNull);
    });
  });

  group('showcase common models', () {
    test('accordion defaults and tolerance', () {
      final a = ShowcaseAccordionModel.fromJson({});
      expect(a.title, '');
      expect(a.items, isEmpty);
      expect(ShowcaseAccordionModel.fromJson({'items': 'x'}).items, isEmpty);
      final i = ShowcaseAccordionItemModel.fromJson({'heading': 1});
      expect(i.heading, '1');
      expect(i.description, '');
    });

    test('app link defaults', () {
      final l = ShowcaseAppLinkModel.fromJson({});
      expect(l.url, '');
      expect(l.label, '');
    });
  });

  group('showcaseServiceRoutes', () {
    test('route enum', () {
      expect(ShowcaseServiceRoutes.screen.name, 'showcase-screen');
      expect(ShowcaseServiceRoutes.screen.path, '/showcase/screen');
    });

    test('exposes a single GoRoute with matching name and path', () {
      expect(showcaseServiceRoutes, hasLength(1));
      expect(showcaseServiceRoutes.single.name, 'showcase-screen');
      expect(showcaseServiceRoutes.single.path, '/showcase/screen');
    });
  });
}
