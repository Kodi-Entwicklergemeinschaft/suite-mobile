import 'package:common_components/common_components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/linkhub_service/data/model/linkhub_service_model.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

void main() {
  group('LinkhubServiceModel.fromAction', () {
    test('defaults variant to list and links/groups to empty', () {
      final m = LinkhubServiceModel.fromAction(id: '1', title: 'T');
      expect(m.id, '1');
      expect(m.title, 'T');
      expect(m.image, isNull);
      expect(m.variant, 'list');
      expect(m.groups, isEmpty);
      expect(m.links, isEmpty);
      expect(m.localityName, isNull);
      expect(m.isAccordion, isFalse);
    });

    test('copies image, variant, locality name and config lists', () {
      final config = ConfigResponseModel().fromJson({
        'links': [
          {'title': 'A', 'url': 'u', 'action': 'url_webview'},
        ],
        'groups': [
          {
            'title': 'G',
            'links': [
              {'title': 'GL', 'url': 'gu'},
            ],
          },
        ],
      });
      final m = LinkhubServiceModel.fromAction(
        id: '1',
        title: 'T',
        image: 'img',
        variant: 'accordion',
        config: config,
        localityName: 'Musterstadt',
      );
      expect(m.image, 'img');
      expect(m.variant, 'accordion');
      expect(m.isAccordion, isTrue);
      expect(m.links.single.title, 'A');
      expect(m.groups.single.links.single.url, 'gu');
      expect(m.localityName, 'Musterstadt');
    });

    test('config without lists yields empty lists', () {
      final m = LinkhubServiceModel.fromAction(
        id: '1',
        title: 'T',
        config: ConfigResponseModel(),
      );
      expect(m.links, isEmpty);
      expect(m.groups, isEmpty);
    });
  });

  group('LinkhubServiceModel.fromLocalityChild', () {
    test('parses groups and links from the raw action config', () {
      const child = LocalityChildService(
        id: 'c',
        title: 'Child',
        image: 'i',
        actionType: 'linkhub',
        actionVariant: 'accordion',
        actionConfig: {
          'groups': [
            {
              'title': 'G1',
              'image': 'gi',
              'links': [
                {'title': 'x', 'url': 'y', 'action': 'url_browser'},
              ],
            },
          ],
          'links': [
            {'title': 'L', 'url': 'U'},
          ],
        },
      );
      final m = LinkhubServiceModel.fromLocalityChild(child);
      expect(m.id, 'c');
      expect(m.title, 'Child');
      expect(m.image, 'i');
      expect(m.variant, 'accordion');
      expect(m.isAccordion, isTrue);
      expect(m.groups.single.title, 'G1');
      expect(m.groups.single.image, 'gi');
      expect(m.groups.single.links.single.isBrowser, isTrue);
      expect(m.links.single.url, 'U');
      expect(m.links.single.action, 'url_browser');
      expect(m.localityName, isNull);
    });

    test('missing or non-list config values give empty lists', () {
      const a = LocalityChildService(
        id: 'a',
        title: 'a',
        actionType: 't',
        actionConfig: {},
      );
      expect(LinkhubServiceModel.fromLocalityChild(a).groups, isEmpty);
      expect(LinkhubServiceModel.fromLocalityChild(a).links, isEmpty);
      expect(LinkhubServiceModel.fromLocalityChild(a).variant, 'list');

      const b = LocalityChildService(
        id: 'b',
        title: 'b',
        actionType: 't',
        actionConfig: {'groups': 'x', 'links': 5},
      );
      expect(LinkhubServiceModel.fromLocalityChild(b).groups, isEmpty);
      expect(LinkhubServiceModel.fromLocalityChild(b).links, isEmpty);
    });

    test('malformed list entries throw', () {
      const c = LocalityChildService(
        id: 'c',
        title: 'c',
        actionType: 't',
        actionConfig: {
          'links': ['not a map'],
        },
      );
      expect(
        () => LinkhubServiceModel.fromLocalityChild(c),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('common_components linkhub models (re-exported)', () {
    test('LinkhubLinkModel defaults', () {
      final l = LinkhubLinkModel.fromJson({});
      expect(l.title, '');
      expect(l.url, '');
      expect(l.action, 'url_browser');
      expect(l.image, isNull);
      expect(l.isBrowser, isTrue);
      expect(l.isWebview, isFalse);
    });

    test('LinkhubLinkModel coerces values to string', () {
      final l = LinkhubLinkModel.fromJson({
        'title': 5,
        'url': 'u',
        'action': 'url_webview',
        'image': 1,
      });
      expect(l.title, '5');
      expect(l.image, '1');
      expect(l.isWebview, isTrue);
    });

    test('LinkhubGroupModel parses nested links and tolerates bad links', () {
      final g = LinkhubGroupModel.fromJson({
        'title': 'G',
        'links': [
          {'title': 'a', 'url': 'b'},
        ],
      });
      expect(g.links, hasLength(1));
      expect(LinkhubGroupModel.fromJson({}).links, isEmpty);
      expect(LinkhubGroupModel.fromJson({'links': 'x'}).links, isEmpty);
      expect(LinkhubGroupModel.fromJson({}).title, '');
    });
  });
}
