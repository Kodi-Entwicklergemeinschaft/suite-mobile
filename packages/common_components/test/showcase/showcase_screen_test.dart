import 'package:common_components/src/showcase/showcase_config_models.dart';
import 'package:common_components/src/showcase/showcase_screen.dart';
import 'package:common_components/src/widgets/app_update_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locale/translation_registry.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    TranslationRegistry.instance.registerTranslations('en', const {
      'no_data': 'No data',
      'showMore': 'Show more',
      'showLess': 'Show less',
      'download_app': 'Download',
      'app_update_required_title': 'Update required',
      'app_update_required_body': 'Please update the app to continue.',
      'app_update_now_button': 'Update now',
    });
    await initWidgetHarness();
  });

  group('models', () {
    test('ShowcaseMode.fromValue', () {
      expect(ShowcaseMode.fromValue('accordion'), ShowcaseMode.accordion);
      expect(ShowcaseMode.fromValue('app_links'), ShowcaseMode.appLinks);
      expect(ShowcaseMode.fromValue('other'), isNull);
      expect(ShowcaseMode.fromValue(null), isNull);
    });

    test('ShowcaseAccordionModel.fromJson parses items', () {
      final model = ShowcaseAccordionModel.fromJson(const {
        'title': 'FAQ',
        'items': [
          {'heading': 'Q1', 'description': 'A1'},
        ],
      });
      expect(model.title, 'FAQ');
      expect(model.items.single.heading, 'Q1');
      expect(model.items.single.description, 'A1');
    });

    test('ShowcaseAccordionModel.fromJson tolerates a missing item list', () {
      final model = ShowcaseAccordionModel.fromJson(const {'title': 'FAQ'});
      expect(model.items, isEmpty);
    });

    test('ShowcaseAppLinkModel.fromJson parses fields', () {
      final model = ShowcaseAppLinkModel.fromJson(const {
        'url': 'https://store',
        'label': 'Store',
      });
      expect(model.url, 'https://store');
      expect(model.label, 'Store');
      expect(ShowcaseAppLinkModel.fromJson(const {}).url, '');
    });
  });

  group('CommonShowcaseScreen', () {
    Widget host({
      ShowcaseMode? mode,
      List<ShowcaseAccordionModel> accordions = const [],
      String? description,
      ShowcaseAppLinkModel? playStore,
      String? imageUrl,
    }) {
      return CommonShowcaseScreen(
        title: 'Showcase',
        imageUrl: imageUrl,
        description: description,
        mode: mode,
        accordions: accordions,
        playStore: playStore,
      );
    }

    testWidgets('renders header and description without a body', (
      tester,
    ) async {
      await tester.pumpWidgetApp(host(description: 'Short description'));
      expect(find.text('Showcase'), findsWidgets);
      expect(find.text('Short description'), findsOneWidget);
      expect(find.byType(ExpansionTile), findsNothing);
    });

    testWidgets('renders accordion sections and expands them', (tester) async {
      await tester.pumpWidgetApp(
        host(
          mode: ShowcaseMode.accordion,
          accordions: const [
            ShowcaseAccordionModel(
              title: 'Section',
              items: [
                ShowcaseAccordionItemModel(
                  heading: 'Question',
                  description: 'Answer',
                ),
              ],
            ),
          ],
        ),
      );
      expect(find.text('Section'), findsOneWidget);
      expect(find.text('Question'), findsNothing);
      await tester.tap(find.text('Section'));
      await tester.pumpAndSettle();
      expect(find.text('Question'), findsOneWidget);
      expect(find.text('Answer'), findsOneWidget);
    });

    testWidgets('shows no body for app links on this platform', (tester) async {
      await tester.pumpWidgetApp(
        host(
          mode: ShowcaseMode.appLinks,
          playStore: const ShowcaseAppLinkModel(
            url: 'https://play.example.com',
            label: 'Play Store',
          ),
        ),
      );
      expect(find.text('Play Store'), findsNothing);
      expect(find.text('Download'), findsNothing);
    });

    testWidgets('renders with a null mode', (tester) async {
      await tester.pumpWidgetApp(host(imageUrl: ''));
      expect(find.text('Showcase'), findsWidgets);
    });
  });

  group('AppUpdateOverlay', () {
    Widget host({Brightness platformBrightness = Brightness.light}) {
      return MediaQuery(
        data: MediaQueryData(platformBrightness: platformBrightness),
        child: Scaffold(body: AppUpdateOverlay(onUpdate: () {})),
      );
    }

    testWidgets('shows the update copy and fires onUpdate', (tester) async {
      var updates = 0;
      await tester.pumpWidgetApp(
        Scaffold(body: AppUpdateOverlay(onUpdate: () => updates++)),
      );
      expect(find.text('Update required'), findsOneWidget);
      expect(find.text('Please update the app to continue.'), findsOneWidget);
      await tester.tap(find.text('Update now'));
      expect(updates, 1);
    });

    testWidgets('renders the dark card', (tester) async {
      await tester.pumpWidgetApp(host(platformBrightness: Brightness.dark));
      expect(find.text('Update required'), findsOneWidget);
      final materials = tester.widgetList<Material>(
        find.descendant(
          of: find.byType(AppUpdateOverlay),
          matching: find.byType(Material),
        ),
      );
      expect(materials.any((m) => m.color == const Color(0xFF1E1E1E)), isTrue);
    });
  });
}
