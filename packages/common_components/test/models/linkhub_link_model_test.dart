import 'package:common_components/src/linkhub/linkhub_link_model.dart';
import 'package:common_components/src/linkhub/linkhub_group_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LinkhubLinkModel', () {
    test('fromJson and getters', () {
      final json = {
        'title': 'T',
        'url': 'https://example.com',
        'action': 'url_webview',
        'image': 'img',
      };
      final model = LinkhubLinkModel.fromJson(json);
      expect(model.title, 'T');
      expect(model.url, 'https://example.com');
      expect(model.action, 'url_webview');
      expect(model.image, 'img');
      expect(model.isWebview, true);
      expect(model.isBrowser, false);
    });

    test('defaults and browser', () {
      final model = LinkhubLinkModel.fromJson({});
      expect(model.title, '');
      expect(model.url, '');
      expect(model.action, 'url_browser');
      expect(model.isWebview, false);
      expect(model.isBrowser, true);
    });
  });

  group('LinkhubGroupModel', () {
    test('fromJson', () {
      final json = {
        'title': 'Group',
        'image': 'img',
        'links': [
          {'title': 'L1', 'url': 'u1', 'action': 'url_browser'},
        ],
      };
      final model = LinkhubGroupModel.fromJson(json);
      expect(model.title, 'Group');
      expect(model.image, 'img');
      expect(model.links.length, 1);
    });

    test('fromJson with missing/invalid links', () {
      final model = LinkhubGroupModel.fromJson({'title': 'G'});
      expect(model.links, isEmpty);
      final model2 = LinkhubGroupModel.fromJson({'title': 'G', 'links': null});
      expect(model2.links, isEmpty);
    });
  });
}
