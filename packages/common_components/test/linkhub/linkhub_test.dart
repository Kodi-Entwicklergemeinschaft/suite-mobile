import 'package:common_components/src/handler/launcher_handler.dart';
import 'package:common_components/src/handler/web_view_handler.dart';
import 'package:common_components/src/short_code/controller/controller.dart';
import 'package:common_components/src/linkhub/linkhub_group_model.dart';
import 'package:common_components/src/linkhub/linkhub_link_model.dart';
import 'package:common_components/src/linkhub/linkhub_screen.dart';
import 'package:common_components/src/linkhub/linkhub_search_controller.dart';
import 'package:common_components/src/widgets/common_web_view_widget/common_web_view_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/provider_container.dart';
import '../helpers/widget_harness.dart';

const _browserLink = LinkhubLinkModel(
  title: 'City portal',
  url: 'https://example.com',
  action: 'url_browser',
);

const _webLink = LinkhubLinkModel(
  title: 'Opening hours',
  url: 'https://example.com/hours',
  action: 'url_webview',
);

const _group = LinkhubGroupModel(
  title: 'Services',
  links: [_browserLink, _webLink],
);

class _MockShortCodeController extends Mock implements ShortCodeController {}

class _FakeLauncher extends LauncherHandler {
  _FakeLauncher() : super(shortCodeController: _MockShortCodeController());

  String? last;

  @override
  void executeAction(
    BuildContext context,
    dynamic data, {
    String? title,
    bool shortCodeRequired = false,
  }) {
    last = data as String;
  }
}

class _FakeWebViewHandler extends WebViewHandler {
  CommonWebViewWidgetParams? last;

  @override
  void executeAction(BuildContext context, dynamic data, {String? title}) {
    last = data as CommonWebViewWidgetParams;
  }
}

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  group('models', () {
    test('LinkhubLinkModel flags and json', () {
      expect(_webLink.isWebview, isTrue);
      expect(_webLink.isBrowser, isFalse);
      expect(_browserLink.isBrowser, isTrue);
      final parsed = LinkhubLinkModel.fromJson(const {
        'title': 'T',
        'url': 'U',
        'action': 'url_webview',
        'image': 'I',
      });
      expect(parsed.title, 'T');
      expect(parsed.url, 'U');
      expect(parsed.image, 'I');
      expect(parsed.isWebview, isTrue);
      expect(LinkhubLinkModel.fromJson(const {}).action, 'url_browser');
    });

    test('LinkhubGroupModel json parses nested links', () {
      final group = LinkhubGroupModel.fromJson(const {
        'title': 'G',
        'image': 'I',
        'links': [
          {'title': 'L', 'url': 'U', 'action': 'url_browser'},
        ],
      });
      expect(group.title, 'G');
      expect(group.image, 'I');
      expect(group.links.single.title, 'L');
      expect(LinkhubGroupModel.fromJson(const {}).links, isEmpty);
    });
  });

  group('search notifier', () {
    test('seed and search filter links and groups', () {
      final container = makeContainer();
      final key = Object();
      container.listen(linkhubSearchProvider(key), (_, __) {});
      final notifier = container.read(linkhubSearchProvider(key).notifier);

      notifier.seed(const [_browserLink, _webLink], const [_group]);
      var state = container.read(linkhubSearchProvider(key));
      expect(state.filteredLinks.length, 2);
      expect(state.filteredGroups.single.links.length, 2);
      expect(state.hasActiveSearch, isFalse);

      notifier.search('  HOURS ');
      state = container.read(linkhubSearchProvider(key));
      expect(state.query, 'hours');
      expect(state.hasActiveSearch, isTrue);
      expect(state.filteredLinks.single.title, 'Opening hours');
      expect(state.filteredGroups.single.links.single.title, 'Opening hours');

      notifier.search('nothing');
      state = container.read(linkhubSearchProvider(key));
      expect(state.filteredLinks, isEmpty);
      expect(state.filteredGroups, isEmpty);

      notifier.search('');
      state = container.read(linkhubSearchProvider(key));
      expect(state.filteredLinks.length, 2);
      expect(state.hasActiveSearch, isFalse);
    });
  });

  group('CommonLinkhubScreen', () {
    Widget host({
      required bool accordion,
      List<LinkhubLinkModel> links = const [_browserLink, _webLink],
      List<LinkhubGroupModel> groups = const [_group],
      String? localityName,
    }) {
      return CommonLinkhubScreen(
        title: 'Townhall',
        imageUrl: '',
        isAccordion: accordion,
        groups: groups,
        links: links,
        localityName: localityName,
      );
    }

    testWidgets('lists links and searches them', (tester) async {
      await tester.pumpWidgetApp(host(accordion: false));
      await tester.pumpAndSettle();
      expect(find.text('Townhall'), findsWidgets);
      expect(find.text('City portal'), findsOneWidget);
      expect(find.text('Opening hours'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'portal');
      await tester.pumpAndSettle();
      expect(find.text('City portal'), findsOneWidget);
      expect(find.text('Opening hours'), findsNothing);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('dt_no_search_results'), findsOneWidget);
    });

    testWidgets('opens webview links through the handler', (tester) async {
      final webView = _FakeWebViewHandler();
      await tester.pumpWidgetApp(
        host(accordion: false),
        overrides: [webViewHandlerProvider.overrideWithValue(webView)],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Opening hours'));
      await tester.pumpAndSettle();
      expect(webView.last?.url, 'https://example.com/hours');
      expect(webView.last?.title, 'Opening hours');
    });

    testWidgets('browser links go through the launcher handler', (
      tester,
    ) async {
      final launcher = _FakeLauncher();
      await tester.pumpWidgetApp(
        host(accordion: false),
        overrides: [launcherHandler.overrideWithValue(launcher)],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('City portal'));
      await tester.pumpAndSettle();
      expect(launcher.last, 'https://example.com');
    });

    testWidgets('shows the empty links state', (tester) async {
      await tester.pumpWidgetApp(host(accordion: false, links: const []));
      await tester.pumpAndSettle();
      expect(find.text('dt_no_links'), findsOneWidget);
    });

    testWidgets('accordion groups expand and open links', (tester) async {
      final webView = _FakeWebViewHandler();
      await tester.pumpWidgetApp(
        host(accordion: true, localityName: 'Springfield'),
        overrides: [webViewHandlerProvider.overrideWithValue(webView)],
      );
      await tester.pumpAndSettle();
      expect(find.text('Springfield'), findsOneWidget);
      expect(find.text('Services'), findsOneWidget);
      await tester.tap(find.text('Services'));
      await tester.pumpAndSettle();
      expect(find.text('Opening hours'), findsOneWidget);
      await tester.tap(find.text('Opening hours'));
      await tester.pumpAndSettle();
      expect(webView.last?.url, 'https://example.com/hours');
    });

    testWidgets('accordion search expands matching groups', (tester) async {
      await tester.pumpWidgetApp(host(accordion: true));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'opening');
      await tester.pumpAndSettle();
      expect(find.text('Opening hours'), findsOneWidget);
      expect(find.text('City portal'), findsNothing);
    });

    testWidgets('shows the empty accordion state', (tester) async {
      await tester.pumpWidgetApp(
        host(accordion: true, groups: const [], links: const []),
      );
      await tester.pumpAndSettle();
      expect(find.text('dt_no_content'), findsOneWidget);
    });
  });
}
