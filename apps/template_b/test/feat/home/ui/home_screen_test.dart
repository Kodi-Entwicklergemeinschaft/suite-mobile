import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/fav/controller/fav_controller.dart';
import 'package:template_b/feat/fav/state/fav_state.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/home/data/models/company_profile_model.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/home/state/home_state.dart';
import 'package:template_b/feat/home/ui/home_screen.dart';
import 'package:template_b/feat/home/ui/widgets/banner_widget.dart';
import 'package:template_b/feat/home/ui/widgets/category_widget.dart';
import 'package:template_b/feat/home/ui/widgets/company_profile_widget.dart';
import 'package:template_b/feat/home/ui/widgets/locality_widget.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_widget.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:theme/theme.dart';

import '../../../helpers/home_nav_fakes.dart';
import '../../../helpers/screen_harness.dart';
import '../../../helpers/small_features_fakes.dart'
    show FakeAuthNotifier, FakeProfileNotifier;

Map<String, dynamic> _feature(String target) =>
    actionJson('feature', target: target);

Map<String, dynamic> _qa(String id, {Map<String, dynamic>? action}) => {
  'id': id,
  'slug': 'slug-$id',
  'label': 'QA $id',
  'icon': 'http://img/$id.png',
  'action': ?action,
};

void main() {
  late RecordingAnalytics analytics;
  late RecordingTemplateBHandler handler;
  late HomeNavFakeNotifier home;
  late HomeNavFakeFavController fav;

  setUpAll(() async {
    await initScreenHarness();
  });

  setUp(() {
    analytics = RecordingAnalytics();
    handler = RecordingTemplateBHandler();
    fav = HomeNavFakeFavController();
  });

  List<Override> overrides(HomeState state, {bool loggedIn = false}) {
    home = HomeNavFakeNotifier(state);
    return [
      homeProvider.overrideWith(() => home),
      authStateProvider.overrideWith(() => FakeAuthNotifier(loggedIn)),
      profileControllerProvider.overrideWith(() => FakeProfileNotifier()),
      analyticsServiceProvider.overrideWithValue(analytics),
      recordingHandlerOverride(handler),
      ...fakeListingOverrides(['a', 'b', 'zz', '']),
      favControllerProvider.overrideWith(() => fav),
      appThemeProvider.overrideWithValue(favouritesEnabledTheme()),
    ];
  }

  Finder vertical() => find.byType(Scrollable).first;

  /// Scrolls the home list (vertically) until [f] is built and visible.
  Future<void> reveal(WidgetTester t, Finder f, {bool up = false}) async {
    await t.scrollUntilVisible(
      f,
      up ? -150 : 150,
      scrollable: vertical(),
      maxScrolls: 200,
    );
    await t.pump();
  }

  double offset(WidgetTester t) =>
      t.state<ScrollableState>(vertical()).position.pixels;

  Future<GoRouter> pumpHome(
    WidgetTester t,
    List<Map<String, dynamic>> items, {
    List<LocalityItem> localities = const [],
    Set<String> selected = const {},
    bool hasNext = false,
    Size size = const Size(375, 812),
    Brightness brightness = Brightness.light,
    List<CompanyProfileModel> companies = const [],
  }) async {
    final router = await t.pumpScreenNamed(
      const HomeScreen(),
      overrides: overrides(
        HomeState(
          config: buildHomeConfig(items),
          localityItems: localities,
          selectedLocalityIds: selected,
          localityHasNextPage: hasNext,
          companyProfiles: companies,
        ),
      ),
      namedRoutes: [
        AppRouteConstants.featureListing.name,
        AppRouteConstants.helpSupport.name,
        AppRouteConstants.settings.name,
        AppRouteConstants.signIn.name,
      ],
      surfaceSize: size,
      brightness: brightness,
    );
    await t.pump();
    return router;
  }

  List<Map<String, dynamic>> fullConfig({String variant = 'slider'}) => [
    homeItem('header_image', data: {'image': 'http://img/header.png'}),
    homeItem('search_bar'),
    homeItem('hamburger_menu'),
    homeItem(
      'quick_actions',
      data: {
        'label': 'Quick Label',
        'description': 'Quick Desc',
        'items': [_qa('q1', action: _feature('waste')), _qa('q2')],
      },
    ),
    homeItem(
      'localities',
      extra: {'variant': variant, 'maxLocalities': 2},
      data: {'label': 'Loc Label'},
    ),
    homeItem(
      'banner_image',
      data: {
        'label': 'Banner Label',
        'description': 'Banner Desc',
        'image': 'http://img/banner.png',
        'action': _feature('b'),
      },
    ),
    homeItem(
      'content_slider',
      data: {
        'label': 'Slider Label',
        'description': 'Slider Desc',
        'items': [inlineItem('s1', action: _feature('s1')), inlineItem('s2')],
      },
      extra: {
        'hypertext': {'label': 'Read more', 'action': _feature('more')},
      },
    ),
    homeItem(
      'content_feed',
      data: {
        'label': 'Feed Label',
        'description': 'Feed Desc',
        'items': [inlineItem('f1', action: _feature('f1')), inlineItem('f2')],
      },
    ),
    homeItem(
      'partners',
      data: {
        'label': 'Partners Label',
        'items': [
          {'label': 'Partner A', 'image': 'http://img/pa.png'},
        ],
      },
    ),
  ];

  final locs = [locality('l1'), locality('l2'), locality('l3')];

  group('HomeScreen', () {
    testWidgets('no config shows loader, no drawer, refreshes on init', (
      t,
    ) async {
      await t.pumpScreenNamed(
        const HomeScreen(),
        overrides: overrides(HomeState()),
      );
      await t.pump();
      expect(find.byType(CommonCircularProgessIndicator), findsOneWidget);
      expect(find.byType(CustomScrollView), findsNothing);
      expect(home.refreshCalls, 1);
      expect(home.lastRefreshResetLocality, isTrue);
      final scaffold = t.state<ScaffoldState>(find.byType(Scaffold).first);
      expect(scaffold.hasDrawer, isFalse);
    });

    testWidgets('renders every section in slider order', (t) async {
      await pumpHome(t, fullConfig(), localities: locs);
      final offsets = <double>[];
      Future<void> see(Finder f) async {
        await reveal(t, f);
        expect(f, findsWidgets);
        offsets.add(offset(t));
      }

      await see(find.text('Quick Label'));
      expect(find.text('Quick Desc'), findsOneWidget);
      expect(find.byType(CategoryWidget), findsOneWidget);
      await see(find.text('Banner Label'));
      expect(find.byType(BannerWidget), findsOneWidget);
      await see(find.text('Loc Label'));
      expect(find.byType(LocalityWidget), findsOneWidget);
      await see(find.text('Slider Label'));
      expect(find.text('Slider Desc'), findsOneWidget);
      expect(find.text('Title s1'), findsOneWidget);
      expect(find.text('Read more'), findsOneWidget);
      await see(find.text('Feed Label'));
      expect(find.text('Title f2'), findsOneWidget);
      expect(find.text('Sub f1'), findsOneWidget);
      await see(find.text('Partners Label'));
      // sections appear in slider order: scroll offsets never decrease
      for (var i = 1; i < offsets.length; i++) {
        expect(offsets[i], greaterThanOrEqualTo(offsets[i - 1]));
      }
    });

    testWidgets('dropdown variant puts localities first', (t) async {
      await pumpHome(t, fullConfig(variant: 'dropdown'), localities: locs);
      await reveal(t, find.byType(MultiSelectDropdown<LocalityItem>));
      final locOffset = offset(t);
      expect(find.text('Loc Label'), findsNothing);
      await reveal(t, find.text('Quick Label'));
      expect(offset(t), greaterThanOrEqualTo(locOffset));
    });

    testWidgets('hamburger opens drawer and drawer navigates', (t) async {
      final router = await pumpHome(t, fullConfig(), localities: locs);
      await t.tap(find.byIcon(Icons.menu));
      await t.pumpAndSettle();
      expect(find.text('help_support'), findsOneWidget);
      await t.tap(find.text('help_support'));
      await t.pumpAndSettle();
      expect(router.currentLocation, '/${AppRouteConstants.helpSupport.name}');
    });

    testWidgets('search tap pushes listing search', (t) async {
      final router = await pumpHome(t, fullConfig(), localities: locs);
      await t.tap(find.byType(SearchBarWidget));
      await t.pumpAndSettle();
      expect(
        router.currentLocation,
        '/${AppRouteConstants.featureListing.name}',
      );
    });

    testWidgets('quick action tap logs analytics and executes action', (
      t,
    ) async {
      await pumpHome(t, fullConfig(), localities: locs);
      await reveal(t, find.text('QA q1'));
      await t.tap(find.text('QA q1'));
      await t.pump();
      final e = analytics.events.single;
      expect(e.category, 'Category');
      expect(e.action, 'click');
      expect(e.name, 'slug-q1');
      expect(handler.calls, hasLength(1));
      final call = handler.calls.single;
      expect(call.title, 'QA q1');
      expect(call.emitOpenEvent, isFalse);
      expect(call.data.tenantServiceId, 'q1');
      expect(call.data.serviceSlug, 'slug-q1');
    });

    testWidgets('quick action without action only logs analytics', (t) async {
      await pumpHome(t, fullConfig(), localities: locs);
      await reveal(t, find.text('QA q2'));
      await t.tap(find.text('QA q2'));
      await t.pump();
      expect(analytics.events.single.name, 'slug-q2');
      expect(handler.calls, isEmpty);
    });

    testWidgets('banner tap executes banner action', (t) async {
      await pumpHome(t, fullConfig(), localities: locs);
      await reveal(t, find.text('Banner Desc'));
      await t.tap(find.text('Banner Desc'));
      await t.pump();
      expect(handler.calls.single.title, 'Banner Label');
    });

    testWidgets('locality tap toggles, failure shows snackbar, reset clears', (
      t,
    ) async {
      await pumpHome(t, fullConfig(), localities: locs, selected: {'l1'});
      await reveal(t, find.text('Loc l2'));
      await t.tap(find.text('Loc l2'));
      await t.pump();
      expect(home.toggled, ['l2']);
      expect(find.text('maximum_localities_selected'), findsNothing);

      home.toggleResult = false;
      await t.tap(find.text('Loc l3'));
      await t.pump();
      expect(home.toggled, ['l2', 'l3']);
      expect(
        find.textContaining('maximum_localities_selected'),
        findsOneWidget,
      );
      await t.pump(const Duration(seconds: 6));

      await reveal(t, find.byIcon(Icons.refresh), up: true);
      await t.tap(find.byIcon(Icons.refresh));
      await t.pump();
      expect(home.clearCalls, 1);
    });

    testWidgets('dropdown selection forwards to notifier', (t) async {
      await pumpHome(t, fullConfig(variant: 'dropdown'), localities: locs);
      await reveal(t, find.byType(MultiSelectDropdown<LocalityItem>));
      await t.tap(find.byType(MultiSelectDropdown<LocalityItem>));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.text('Loc l1').last);
      await t.pump(const Duration(milliseconds: 400));
      expect(home.selected?.map((e) => e.id), ['l1']);
      await t.tapAt(const Offset(5, 805));
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('inline slider/feed items execute actions; hypertext taps', (
      t,
    ) async {
      await pumpHome(t, fullConfig(), localities: locs);
      await reveal(t, find.text('Title s1'));
      await t.tap(find.text('Title s1'));
      await t.tap(find.text('Title s2')); // no action -> no-op
      await reveal(t, find.text('Read more'));
      await t.tap(find.text('Read more'));
      await reveal(t, find.text('Title f1'));
      await t.tap(find.text('Title f1'));
      await t.pump();
      expect(handler.calls.map((c) => c.title), [
        'Title s1',
        'Read more',
        'Title f1',
      ]);
      expect(handler.calls.first.data.tenantServiceId, 's1');
    });

    testWidgets('favourite heart toggles on inline feed cards', (t) async {
      await pumpHome(t, fullConfig(), localities: locs);
      await reveal(t, find.text('Title f2'));
      expect(find.byIcon(Icons.favorite_border), findsNWidgets(2));
      await t.tap(find.byIcon(Icons.favorite_border).first);
      await t.pump();
      expect(fav.toggled, ['f1']);
    });

    testWidgets('favourited inline card shows filled heart; tap unfavourites', (
      t,
    ) async {
      fav = HomeNavFakeFavController(const FavState(overrides: {'f1': true}));
      await pumpHome(t, fullConfig(), localities: locs);
      await reveal(t, find.text('Title f2'));
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.byIcon(Icons.favorite_border), findsOneWidget);
      await t.tap(find.byIcon(Icons.favorite));
      await t.pump();
      expect(fav.toggled, ['f1']);
      expect(fav.toggledFrom, [true]);
    });

    testWidgets('invisible / empty sections render nothing', (t) async {
      await pumpHome(t, [
        homeItem('header_image', visible: false, data: {'image': 'http://i'}),
        homeItem('search_bar', visible: false),
        homeItem('hamburger_menu', visible: false),
        homeItem('quick_actions', data: {'items': []}),
        homeItem('localities'),
        homeItem('banner_image', visible: false, data: {'image': 'http://i'}),
        homeItem('banner_image'),
        homeItem('content_slider', visible: false),
        homeItem('content_feed', visible: false),
        homeItem('partners', data: {'items': []}),
      ]);
      expect(find.byType(CategoryWidget), findsNothing);
      expect(find.byType(BannerWidget), findsNothing);
      expect(find.byType(LocalityWidget), findsNothing);
      expect(find.byType(SearchBarWidget), findsNothing);
      expect(find.byIcon(Icons.menu), findsNothing);
      final scaffold = t.state<ScaffoldState>(find.byType(Scaffold).first);
      expect(scaffold.hasDrawer, isFalse);
    });

    testWidgets('config with missing sections (all null) still renders', (
      t,
    ) async {
      await pumpHome(t, []);
      expect(find.byType(CustomScrollView), findsOneWidget);
    });

    testWidgets('dark mode renders', (t) async {
      await pumpHome(
        t,
        fullConfig(),
        localities: locs,
        brightness: Brightness.dark,
      );
      expect(find.byType(CategoryWidget), findsOneWidget);
    });

    testWidgets('pull to refresh calls notifier.refresh', (t) async {
      await pumpHome(
        t,
        fullConfig(),
        localities: locs,
        size: const Size(400, 812),
      );
      final before = home.refreshCalls;
      await t.fling(find.byType(CustomScrollView), const Offset(0, 400), 1000);
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      expect(home.refreshCalls, greaterThan(before));
    });
  });

  group('content slider / feed action variants', () {
    Map<String, dynamic> cfg(
      String slug,
      Map<String, dynamic> action, {
      Map<String, dynamic> data = const {},
    }) => homeItem(
      slug,
      data: {
        'label': '$slug label',
        'description': '$slug desc',
        'title': '$slug title',
        'subtitle': '$slug subtitle',
        'image': 'http://img/x.png',
        'action': action,
        ...data,
      },
    );

    final company = CompanyProfileModel(id: 'c1', name: 'Acme');

    testWidgets('slider: job matching renders company profiles', (t) async {
      await pumpHome(
        t,
        [
          cfg(
            'content_slider',
            actionJson(
              'feature',
              target: 'feature_job_matching',
              config: {'category': 'jobs', 'requireLogin': true},
            ),
          ),
        ],
        companies: [company],
      );
      expect(find.byType(CompanyProfileWidget), findsOneWidget);
      expect(find.text('Acme'), findsOneWidget);
    });

    testWidgets('feed: job matching renders company profiles', (t) async {
      await pumpHome(
        t,
        [
          cfg(
            'content_feed',
            actionJson('feature', target: 'feature_job_matching'),
            data: {'limit': 2},
          ),
        ],
        companies: [company],
      );
      expect(find.byType(CompanyProfileWidget), findsOneWidget);
    });

    testWidgets('slider and feed: category target uses ListingWidget', (
      t,
    ) async {
      await pumpHome(t, [
        cfg(
          'content_slider',
          actionJson('feature', target: 'category', config: {'category': 'a'}),
          data: {'limit': 4},
        ),
        cfg(
          'content_feed',
          actionJson('feature', target: 'category', config: {'category': 'b'}),
        ),
      ]);
      final lists = t.widgetList<ListingWidget>(find.byType(ListingWidget));
      expect(lists, hasLength(2));
      expect(lists.map((l) => l.orientation).toSet(), {
        Axis.horizontal,
        Axis.vertical,
      });
      expect(lists.map((l) => l.categorySlug).toSet(), {'a', 'b'});
      expect(lists.firstWhere((l) => l.categorySlug == 'a').maxItems, 4);
    });

    testWidgets('slider and feed: direct action cards execute action', (
      t,
    ) async {
      await pumpHome(t, [
        cfg('content_slider', actionJson('url_webview')),
        cfg('content_feed', actionJson('url_browser')),
      ]);
      expect(find.text('content_slider title'), findsOneWidget);
      expect(find.text('content_feed title'), findsOneWidget);
      expect(find.text('content_feed subtitle'), findsOneWidget);
      await t.tap(find.text('content_slider title'));
      await t.tap(find.text('content_feed title'));
      await t.pump();
      expect(handler.calls, hasLength(2));
      expect(handler.calls.map((c) => c.title), [
        'content_slider title',
        'content_feed title',
      ]);
    });

    testWidgets('slider: unsupported action renders nothing', (t) async {
      await pumpHome(t, [
        homeItem(
          'content_slider',
          data: {'label': 'nothing here', 'action': actionJson('category')},
        ),
      ]);
      expect(find.text('nothing here'), findsNothing);
    });

    testWidgets('feed: no action/items falls back to ListingWidget', (t) async {
      await pumpHome(t, [
        homeItem('content_feed', data: {'label': 'Fallback'}),
      ]);
      expect(find.byType(ListingWidget), findsOneWidget);
      expect(find.text('Fallback'), findsOneWidget);
    });

    testWidgets('feed: type category without target falls back to listing', (
      t,
    ) async {
      await pumpHome(t, [
        homeItem(
          'content_feed',
          data: {
            'label': 'Cat',
            'action': actionJson('category', config: {'category': 'zz'}),
          },
        ),
      ]);
      expect(
        t.widget<ListingWidget>(find.byType(ListingWidget)).categorySlug,
        'zz',
      );
    });
  });
}
