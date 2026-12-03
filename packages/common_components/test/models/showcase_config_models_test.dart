import 'package:common_components/src/showcase/showcase_config_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ShowcaseMode', () {
    test('fromValue', () {
      expect(ShowcaseMode.fromValue('accordion'), ShowcaseMode.accordion);
      expect(ShowcaseMode.fromValue('app_links'), ShowcaseMode.appLinks);
      expect(ShowcaseMode.fromValue('unknown'), null);
    });
  });

  group('Showcase models', () {
    test('ShowcaseAccordionItemModel fromJson', () {
      final m = ShowcaseAccordionItemModel.fromJson({
        'heading': 'h',
        'description': 'd',
      });
      expect(m.heading, 'h');
      expect(m.description, 'd');
    });

    test('ShowcaseAccordionModel fromJson', () {
      final m = ShowcaseAccordionModel.fromJson({
        'title': 't',
        'items': [
          {'heading': 'h1', 'description': 'd1'},
        ],
      });
      expect(m.title, 't');
      expect(m.items.length, 1);
      final m2 = ShowcaseAccordionModel.fromJson({'title': 't'});
      expect(m2.items, isEmpty);
    });

    test('ShowcaseAppLinkModel fromJson', () {
      final m = ShowcaseAppLinkModel.fromJson({'url': 'u', 'label': 'l'});
      expect(m.url, 'u');
      expect(m.label, 'l');
    });
  });
}
