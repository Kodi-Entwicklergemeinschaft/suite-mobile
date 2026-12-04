import 'package:common_components/common_components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

void main() {
  group('FiltersResponseModel', () {
    test('fromJson maps default key and list', () {
      final m = FiltersResponseModel().fromJson({
        'enabled': ['a', 'b'],
        'default': 'a',
        'nearbyRadiusMeters': 500,
      });
      expect(m.enabled, ['a', 'b']);
      expect(m.defaultFilter, 'a');
      expect(m.nearbyRadiusMeters, 500);
    });

    test('toJson round trip', () {
      final json = {
        'enabled': ['x'],
        'default': 'x',
        'nearbyRadiusMeters': 10,
      };
      expect(FiltersResponseModel().fromJson(json).toJson(), json);
    });

    test('missing keys give nulls', () {
      final m = FiltersResponseModel().fromJson({});
      expect(m.enabled, isNull);
      expect(m.defaultFilter, isNull);
      expect(m.nearbyRadiusMeters, isNull);
    });

    test('wrong types throw', () {
      expect(
        () => FiltersResponseModel().fromJson({'enabled': 'abc'}),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => FiltersResponseModel().fromJson({'nearbyRadiusMeters': 'x'}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('ConfigResponseModel', () {
    final full = {
      'category': 'events',
      'filters': {
        'enabled': ['today'],
        'default': 'today',
      },
      'view': 'list',
      'url': 'https://x.de',
      'embedHtml': '<b/>',
      'layout': 'grid',
      'toolbar': true,
      'injectTenant': false,
      'children': [
        {'id': 'c1', 'label': 'Child'},
      ],
      'requireShortCode': true,
      'requireLogin': true,
      'requireLocalityServices': false,
      'localityMode': 'single',
      'tenantServiceId': 'ts',
      'showBgImage': true,
      'serviceHubLightBGImage': 'l.png',
      'serviceHubDarkBGImage': 'd.png',
      'links': [
        {'title': 'L', 'url': 'u', 'action': 'url_webview', 'image': 'i'},
      ],
      'groups': [
        {
          'title': 'G',
          'image': 'gi',
          'links': [
            {'title': 'GL', 'url': 'gu'},
          ],
        },
      ],
    };

    test('fromJson parses every field', () {
      final m = ConfigResponseModel().fromJson(full);
      expect(m.category, 'events');
      expect(m.filters?.defaultFilter, 'today');
      expect(m.view, 'list');
      expect(m.url, 'https://x.de');
      expect(m.embedHtml, '<b/>');
      expect(m.layout, 'grid');
      expect(m.toolbar, true);
      expect(m.injectTenant, false);
      expect(m.children?.single.label, 'Child');
      expect(m.requiredShortCode, true);
      expect(m.requireLogin, true);
      expect(m.requireLocalityServices, false);
      expect(m.localityMode, 'single');
      expect(m.tenantServiceId, 'ts');
      expect(m.showBgImage, true);
      expect(m.serviceHubLightBGImage, 'l.png');
      expect(m.serviceHubDarkBGImage, 'd.png');
      expect(m.links?.single.title, 'L');
      expect(m.links?.single.isWebview, isTrue);
      expect(m.groups?.single.title, 'G');
      expect(m.groups?.single.links.single.action, 'url_browser');
    });

    test('empty json gives all nulls', () {
      final m = ConfigResponseModel().fromJson({});
      expect(m.category, isNull);
      expect(m.filters, isNull);
      expect(m.children, isNull);
      expect(m.links, isNull);
      expect(m.groups, isNull);
      expect(m.requiredShortCode, isNull);
    });

    test('toJson emits nested structures', () {
      final out = ConfigResponseModel().fromJson(full).toJson();
      expect(out['category'], 'events');
      expect((out['filters'] as Map)['default'], 'today');
      expect((out['children'] as List).single['label'], 'Child');
      expect((out['links'] as List).single['url'], 'u');
      final group = (out['groups'] as List).single as Map;
      expect(group['title'], 'G');
      expect((group['links'] as List).single['title'], 'GL');
    });

    test('require-short-code key differs between fromJson and toJson', () {
      // Current behaviour: parsed from "requireShortCode" but emitted as
      // "requiredShortCode", so the value does not round-trip.
      final m = ConfigResponseModel().fromJson({'requireShortCode': true});
      final out = m.toJson();
      expect(out.containsKey('requireShortCode'), isFalse);
      expect(out['requiredShortCode'], true);
      expect(ConfigResponseModel().fromJson(out).requiredShortCode, isNull);
    });

    test('wrong types throw', () {
      expect(
        () => ConfigResponseModel().fromJson({'toolbar': 'yes'}),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => ConfigResponseModel().fromJson({'children': 'x'}),
        throwsA(isA<TypeError>()),
      );
    });

    test('empty lists are preserved', () {
      final m = ConfigResponseModel().fromJson({
        'children': [],
        'links': [],
        'groups': [],
      });
      expect(m.children, isEmpty);
      expect(m.links, isEmpty);
      expect(m.groups, isEmpty);
    });
  });

  group('ActionResponseModel', () {
    test('fromJson parses plain action', () {
      final a = ActionResponseModel().fromJson({
        'type': 'feature',
        'target': 'poi',
        'variant': 'list',
        'localityMode': 'multi',
        'tenantServiceId': 'ts',
        'config': {'category': 'c'},
      });
      expect(a.type, 'feature');
      expect(a.target, 'poi');
      expect(a.variant, 'list');
      expect(a.localityMode, 'multi');
      expect(a.tenantServiceId, 'ts');
      expect(a.config?.category, 'c');
    });

    test('fromJson parses flat showcase payload', () {
      final a = ActionResponseModel().fromJson({
        'type': 'showcase',
        'mode': 'app_links',
        'appStore': {'url': 'a', 'label': 'App Store'},
        'playStore': {'url': 'p', 'label': 'Play'},
        'accordions': [
          {
            'title': 'T',
            'items': [
              {'heading': 'h', 'description': 'd'},
            ],
          },
        ],
      });
      expect(a.mode, 'app_links');
      expect(a.appStore?.label, 'App Store');
      expect(a.playStore?.url, 'p');
      expect(a.accordions?.single.title, 'T');
      expect(a.accordions?.single.items.single.heading, 'h');
    });

    test('programmatic fields are not set by fromJson', () {
      final a = ActionResponseModel().fromJson({'type': 't'});
      expect(a.serviceSlug, isNull);
      expect(a.serviceImage, isNull);
      expect(a.serviceDescription, isNull);
      expect(a.localityId, isNull);
      expect(a.localityName, isNull);
    });

    test('toJson contains only the core keys', () {
      final a = ActionResponseModel(
        type: 't',
        target: 'x',
        variant: 'v',
        localityMode: 'm',
        tenantServiceId: 'id',
        mode: 'app_links',
      );
      expect(a.toJson(), {
        'type': 't',
        'target': 'x',
        'config': null,
        'variant': 'v',
        'localityMode': 'm',
        'tenantServiceId': 'id',
      });
    });

    test('fromLocalityChild copies action info', () {
      const child = LocalityChildService(
        id: 'c1',
        title: 'Town hall',
        image: 'img',
        actionType: 'linkhub',
        actionTarget: 'tgt',
        actionConfig: {'category': 'cat'},
        actionVariant: 'accordion',
      );
      final a = ActionResponseModel.fromLocalityChild(
        child,
        localityId: 'loc',
        localityName: 'Musterstadt',
      );
      expect(a.type, 'linkhub');
      expect(a.target, 'tgt');
      expect(a.variant, 'accordion');
      expect(a.tenantServiceId, 'c1');
      expect(a.serviceImage, 'img');
      expect(a.localityId, 'loc');
      expect(a.localityName, 'Musterstadt');
      expect(a.config?.category, 'cat');
    });

    test('fromLocalityChild with empty config has null config', () {
      const child = LocalityChildService(
        id: 'c',
        title: 't',
        actionType: 'x',
        actionConfig: {},
      );
      final a = ActionResponseModel.fromLocalityChild(child, localityId: 'l');
      expect(a.config, isNull);
      expect(a.localityName, isNull);
    });
  });

  group('ServiceResponseModel', () {
    final json = {
      'id': 'id1',
      'slug': 'slug1',
      'label': 'Label',
      'title': 'Title',
      'subtitle': 'Sub',
      'description': 'Desc',
      'image': 'img.png',
      'icon': 'icon.png',
      'serviceType': 'hub',
      'serviceTemplateId': 'tpl',
      'titleBackgroundColor': '#fff',
      'descriptionBackgroundColor': '#000',
      'order': 3,
      'action': {'type': 'feature', 'target': 'poi'},
    };

    test('fromJson maps "image" to serviceImage', () {
      final m = ServiceResponseModel().fromJson(json);
      expect(m.id, 'id1');
      expect(m.slug, 'slug1');
      expect(m.label, 'Label');
      expect(m.title, 'Title');
      expect(m.subtitle, 'Sub');
      expect(m.description, 'Desc');
      expect(m.serviceImage, 'img.png');
      expect(m.icon, 'icon.png');
      expect(m.serviceType, 'hub');
      expect(m.serviceTemplateId, 'tpl');
      expect(m.titleBackgroundColor, '#fff');
      expect(m.descriptionBackgroundColor, '#000');
      expect(m.order, 3);
      expect(m.action?.type, 'feature');
    });

    test('empty json gives all nulls', () {
      final m = ServiceResponseModel().fromJson({});
      expect(m.id, isNull);
      expect(m.action, isNull);
      expect(m.order, isNull);
    });

    test('toJson emits image and actionConfig keys', () {
      final out = ServiceResponseModel().fromJson(json).toJson();
      expect(out['image'], 'img.png');
      expect(out['id'], 'id1');
      expect(out['order'], 3);
      expect((out['actionConfig'] as Map)['type'], 'feature');
      expect(out.containsKey('action'), isFalse);
    });

    test('action does not survive toJson -> fromJson (key mismatch)', () {
      // Current behaviour: toJson writes "actionConfig" while fromJson reads
      // "action", so the action is lost on a round trip.
      final back = ServiceResponseModel().fromJson(
        ServiceResponseModel().fromJson(json).toJson(),
      );
      expect(back.id, 'id1');
      expect(back.action, isNull);
    });

    test('nested hub children are parsed recursively', () {
      final m = ServiceResponseModel().fromJson({
        'id': 'hub',
        'action': {
          'type': 'service_hub',
          'config': {
            'children': [
              {
                'id': 'k1',
                'label': 'Kid',
                'action': {
                  'config': {
                    'children': [
                      {'id': 'gk', 'label': 'Grandkid'},
                    ],
                  },
                },
              },
            ],
          },
        },
      });
      final kids = m.action!.config!.children!;
      expect(kids.single.label, 'Kid');
      expect(kids.single.action!.config!.children!.single.label, 'Grandkid');
    });

    test('wrong types throw', () {
      expect(
        () => ServiceResponseModel().fromJson({'order': '3'}),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => ServiceResponseModel().fromJson({'label': 5}),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => ServiceResponseModel().fromJson({'action': 'x'}),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
