import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/core/constants/home_screen_constant.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';

Map<String, dynamic> _fullHome() => {
  'home': [
    {
      'id': 'h1',
      'slug': 'header_image',
      'visible': true,
      'data': {'label': 'Hi', 'description': 'desc', 'image_url': 'http://i/h'},
    },
    {
      'id': 's1',
      'slug': 'search_bar',
      'data': {'label': 'Search', 'description': 'find'},
    },
    {'id': 'm1', 'slug': 'hamburger_menu', 'visible': false},
    {
      'id': 'q1',
      'slug': 'quick_actions',
      'data': {
        'label': 'Quick',
        'items': [
          {'id': 'a', 'slug': 'waste', 'label': 'Waste'},
        ],
      },
    },
    {
      'id': 'l1',
      'slug': 'localities',
      'variant': 'dropdown',
      'maxLocalities': 5,
      'data': {'title': 'Pick'},
    },
    {
      'id': 'b1',
      'slug': 'banner_image',
      'data': {
        'image': 'http://i/b1',
        'action': {'type': 'link'},
      },
    },
    {
      'id': 'b2',
      'slug': 'banner_image',
      'data': {'image_url': 'http://i/b2'},
    },
    {
      'id': 'cs',
      'slug': 'content_slider',
      'hypertext': {'label': 'More'},
      'data': {
        'title': 'Slider',
        'limit': 3,
        'items': [
          {'id': 'i1', 'title': 'T', 'label': 'L'},
          'not-a-map',
        ],
      },
    },
    {
      'id': 'cf',
      'slug': 'content_feed',
      'data': {'title': 'Feed', 'serviceId': 'svc'},
    },
    {
      'id': 'p',
      'slug': 'partners',
      'data': {
        'items': [
          {'label': 'P1', 'image': 'x'},
        ],
      },
    },
    {'slug': 'add_listing'},
  ],
};

void main() {
  group('HomeConfigModel.fromJson', () {
    test('parses all components, preserves order, skips unknown slugs', () {
      final m = HomeConfigModel(order: []).fromJson(_fullHome());
      expect(m.order, [
        HomeScreenConstant.headerImage,
        HomeScreenConstant.searchBar,
        HomeScreenConstant.hamburgerMenu,
        HomeScreenConstant.quickActions,
        HomeScreenConstant.localities,
        HomeScreenConstant.bannerImage,
        HomeScreenConstant.contentSlider,
        HomeScreenConstant.contentFeed,
        HomeScreenConstant.partners,
      ]);
      expect(m.header!.image, 'http://i/h');
      expect(m.header!.visible, isTrue);
      expect(m.searchBar!.label, 'Search');
      expect(m.hamburgerMenu!.visible, isFalse);
      expect(m.quickActions!.items.single.slug, 'waste');
      expect(m.localities!.variant, LocalityVariant.dropdown);
      expect(m.localities!.maxLocalities, 5);
      expect(m.localities!.title, 'Pick');
      expect(m.banners.length, 2);
      expect(m.banners[0].action!.type, 'link');
      expect(m.banners[1].image, 'http://i/b2');
      expect(m.contentSlider!.hypertext!.label, 'More');
      expect(m.contentSlider!.items!.length, 1, reason: 'non-map skipped');
      expect(m.contentFeed!.serviceId, 'svc');
      expect(m.partners!.items.single.label, 'P1');
    });

    test('empty / missing home yields empty order', () {
      expect(HomeConfigModel(order: []).fromJson({}).order, isEmpty);
      expect(
        HomeConfigModel(order: []).fromJson({'home': []}).banners,
        isEmpty,
      );
    });

    test('toJson emits banners individually and round-trips', () {
      final m = HomeConfigModel(order: []).fromJson(_fullHome());
      final json = m.toJson();
      final list = json['home'] as List;
      final slugs = list.map((e) => (e as Map)['slug']).toList();
      expect(slugs.where((s) => s == 'banner_image').length, 2);
      final again = HomeConfigModel(order: []).fromJson(json);
      expect(again.banners.length, 2);
      expect(again.header!.label, 'Hi');
      expect(again.localities!.maxLocalities, 5);
    });
  });

  group('config defaults and compat', () {
    test('visible defaults to true when missing in json', () {
      expect(HeaderConfig.fromJson({}).visible, isTrue);
      expect(SearchBarConfig.fromJson({}).visible, isTrue);
      expect(PartnersConfig.fromJson({}).items, isEmpty);
      expect(QuickActionsConfig.fromJson({}).items, isEmpty);
    });

    test('constructor default visible is false', () {
      expect(HeaderConfig().visible, isFalse);
      expect(LocalitiesConfig().maxLocalities, 3);
    });

    test('LocalitiesConfig falls back to data.max_selection', () {
      final c = LocalitiesConfig.fromJson({
        'data': {'max_selection': 7},
      });
      expect(c.maxLocalities, 7);
      expect(c.variant, LocalityVariant.slider);
    });

    test('LocalityVariant.fromValue', () {
      expect(LocalityVariant.fromValue('dropdown'), LocalityVariant.dropdown);
      expect(LocalityVariant.fromValue('slider'), LocalityVariant.slider);
      expect(LocalityVariant.fromValue(null), LocalityVariant.slider);
      expect(LocalityVariant.fromValue('zzz'), LocalityVariant.slider);
    });

    test('toJson omits null fields', () {
      final j = HeaderConfig(visible: true).toJson();
      expect(j.containsKey('id'), isFalse);
      expect(j['data'], isEmpty);
      expect(j['slug'], 'header_image');
    });

    test('TemplateBActionItem displayTitle fallbacks', () {
      expect(
        const TemplateBActionItem(title: 'T', label: 'L').displayTitle,
        'T',
      );
      expect(const TemplateBActionItem(label: 'L').displayTitle, 'L');
      expect(const TemplateBActionItem().displayTitle, '');
    });

    test('TemplateBActionItem round trip', () {
      final i = TemplateBActionItem.fromJson({
        'id': '1',
        'label': 'l',
        'image': 'i',
        'icon': 'ic',
        'title': 't',
        'subtitle': 's',
        'description': 'd',
        'action': {'type': 'link', 'target': 'x'},
      });
      final j = i.toJson();
      expect(j['id'], '1');
      expect(j['subtitle'], 's');
      expect(i.action!.type, 'link');
    });

    test('wrong type for id throws', () {
      expect(
        () => TemplateBActionItem.fromJson({'id': 5}),
        throwsA(isA<TypeError>()),
      );
    });

    test('HypertextModel and PartnerItem', () {
      expect(HypertextModel.fromJson({}).label, isNull);
      expect(HypertextModel(label: 'x').toJson(), {'label': 'x'});
      expect(PartnerItem.fromJson({'label': 'a'}).toJson(), {'label': 'a'});
    });
  });

  group('LocalityItem', () {
    test('fromJson with aliases and defaults', () {
      final i = LocalityItem().fromJson({
        'id': 'x',
        'label': 'Name',
        'is_active': false,
        'isSelected': true,
        'centerLat': 1,
        'image': 5,
      });
      expect(i.name, 'Name');
      expect(i.label, 'Name');
      expect(i.isActive, isFalse);
      expect(i.isSelected, isTrue);
      expect(i.centerLat, 1.0);
      expect(i.image, '5');
    });

    test('fromJson empty gives defaults', () {
      final i = LocalityItem().fromJson({});
      expect(i.id, '');
      expect(i.isActive, isTrue);
      expect(i.isSelected, isFalse);
    });

    test('equality by id only', () {
      expect(
        LocalityItem(id: 'a', name: 'x'),
        LocalityItem(id: 'a', name: 'y'),
      );
      expect(LocalityItem(id: 'a'), isNot(LocalityItem(id: 'b')));
      expect(LocalityItem(id: 'a').hashCode, 'a'.hashCode);
    });

    test('toJson omits nulls', () {
      final j = LocalityItem(id: 'a').toJson();
      expect(j, {'id': 'a', 'isActive': true, 'isSelected': false});
    });
  });

  group('LocalityListResponse / meta', () {
    test('parses wrapped data', () {
      final r = LocalityListResponse().fromJson({
        'success': true,
        'statusCode': 200,
        'data': {
          'items': [
            {'id': '1'},
            {'id': '2'},
          ],
          'userSelectedLocalityIds': ['1'],
          'meta': {'page': 2, 'limit': 5, 'total': 9, 'hasNextPage': true},
        },
      });
      expect(r.items.length, 2);
      expect(r.userSelectedLocalityIds, ['1']);
      expect(r.meta.page, 2);
      expect(r.meta.hasNextPage, isTrue);
      expect(r.success, isTrue);
      expect(r.statusCode, '200');
    });

    test('parses unwrapped json and missing meta', () {
      final r = LocalityListResponse().fromJson({
        'items': [
          {'id': '1'},
        ],
      });
      expect(r.items.single.id, '1');
      expect(r.meta.page, 1);
      expect(r.meta.limit, 10);
      expect(r.meta.hasNextPage, isFalse);
    });

    test('empty json', () {
      final r = LocalityListResponse().fromJson({});
      expect(r.items, isEmpty);
      expect(r.userSelectedLocalityIds, isEmpty);
    });

    test('toJson', () {
      final j = LocalityListResponse(
        items: [LocalityItem(id: 'a')],
        userSelectedLocalityIds: ['a'],
      ).toJson();
      expect((j['items'] as List).length, 1);
      expect(j['userSelectedLocalityIds'], ['a']);
    });
  });
}
