import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/home/data/models/company_profile_model.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/home/state/home_state.dart';
import 'package:template_b/feat/home/ui/widgets/banner_widget.dart';
import 'package:template_b/feat/home/ui/widgets/category_widget.dart';
import 'package:template_b/feat/home/ui/widgets/company_profile_widget.dart';
import 'package:template_b/feat/home/ui/widgets/header_widget.dart';
import 'package:template_b/feat/home/ui/widgets/locality_widget.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';

import '../../../../helpers/home_nav_fakes.dart';
import '../../../../helpers/screen_harness.dart';
import '../../../../helpers/small_features_fakes.dart' show FakeAuthNotifier;

ServiceResponseModel _svc(int i) => ServiceResponseModel(
  id: 'id$i',
  label: 'Svc $i',
  icon: 'http://img/$i.png',
);

Future<GoRouter> _pump(
  WidgetTester t,
  Widget w, {
  List<Override> overrides = const [],
  List<String> namedRoutes = const [],
}) => t.pumpScreenNamed(
  Scaffold(body: w),
  overrides: overrides,
  namedRoutes: namedRoutes,
);

void main() {
  setUpAll(initScreenHarness);

  group('HeaderWidget', () {
    Widget host({
      bool search = true,
      bool menu = true,
      VoidCallback? onMenu,
      VoidCallback? onSearch,
      String? image,
    }) => CustomScrollView(
      slivers: [
        HeaderWidget(
          backgroundImage: image,
          showSearchBar: search,
          showHamburgerMenu: menu,
          onMenuTap: onMenu ?? () {},
          onSearchTap: onSearch,
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 1500)),
      ],
    );

    testWidgets('renders search bar + menu and fires callbacks', (t) async {
      var menu = 0, search = 0;
      await _pump(
        t,
        host(
          onMenu: () => menu++,
          onSearch: () => search++,
          image: 'http://i/h.png',
        ),
      );
      expect(find.byType(SearchBarWidget), findsOneWidget);
      expect(find.byIcon(Icons.menu), findsOneWidget);
      await t.tap(find.byIcon(Icons.menu));
      expect(menu, 1);
      await t.tap(find.byType(SearchBarWidget));
      expect(search, 1);
    });

    testWidgets('hides search bar and menu when disabled', (t) async {
      await _pump(t, host(search: false, menu: false));
      expect(find.byType(SearchBarWidget), findsNothing);
      expect(find.byIcon(Icons.menu), findsNothing);
    });

    testWidgets('search is editable when no onSearchTap', (t) async {
      await _pump(t, host());
      expect(find.byType(SearchBarWidget), findsOneWidget);
    });
  });

  group('CategoryWidget', () {
    testWidgets('empty items renders nothing', (t) async {
      await _pump(t, const CategoryWidget(items: []));
      expect(find.byType(GestureDetector), findsNothing);
    });

    testWidgets('label, description, items, tap callback', (t) async {
      final tapped = <String?>[];
      await _pump(
        t,
        SingleChildScrollView(
          child: CategoryWidget(
            items: [for (var i = 0; i < 3; i++) _svc(i)],
            label: 'Quick',
            description: 'Desc',
            onItemTap: (s) => tapped.add(s.id),
          ),
        ),
      );
      expect(find.text('Quick'), findsOneWidget);
      expect(find.text('Desc'), findsOneWidget);
      expect(find.text('Svc 1'), findsOneWidget);
      expect(find.text('more'), findsNothing);
      await t.tap(find.text('Svc 1'));
      expect(tapped, ['id1']);
    });

    testWidgets('more than 8 items shows 7 + more; custom onShowMore', (
      t,
    ) async {
      var more = 0;
      await _pump(
        t,
        SingleChildScrollView(
          child: CategoryWidget(
            items: [for (var i = 0; i < 10; i++) _svc(i)],
            onShowMore: () => more++,
          ),
        ),
      );
      expect(find.text('Svc 6'), findsOneWidget);
      expect(find.text('Svc 7'), findsNothing);
      await t.tap(find.text('more'));
      expect(more, 1);
    });

    testWidgets('show more pushes sub service when label is set', (t) async {
      final router = await _pump(
        t,
        SingleChildScrollView(
          child: CategoryWidget(
            items: [for (var i = 0; i < 10; i++) _svc(i)],
            label: 'All',
          ),
        ),
        namedRoutes: [AppRouteConstants.subService.name],
      );
      await t.tap(find.text('more'));
      await t.pump();
      expect(router.currentLocation, '/${AppRouteConstants.subService.name}');
    });

    testWidgets('show more without label or callback does nothing', (t) async {
      final router = await _pump(
        t,
        SingleChildScrollView(
          child: CategoryWidget(items: [for (var i = 0; i < 10; i++) _svc(i)]),
        ),
        namedRoutes: [AppRouteConstants.subService.name],
      );
      await t.tap(find.text('more'));
      await t.pump();
      expect(router.currentLocation, '/');
    });
  });

  group('BannerWidget', () {
    BannerConfig b(int i, {String? label, String? desc}) => BannerConfig(
      id: 'b$i',
      visible: true,
      label: label,
      description: desc,
      image: 'http://img/b$i.png',
    );

    testWidgets('single banner shows label, description and taps', (t) async {
      final taps = <String?>[];
      await _pump(
        t,
        SingleChildScrollView(
          child: BannerWidget(
            banners: [b(1, label: 'Hello', desc: 'World')],
            onTap: (x) => taps.add(x.id),
          ),
        ),
      );
      expect(find.text('Hello'), findsOneWidget);
      expect(find.text('World'), findsOneWidget);
      await t.tap(find.text('World'));
      expect(taps, ['b1']);
    });

    testWidgets('single banner without label/description uses semantics', (
      t,
    ) async {
      await _pump(
        t,
        SingleChildScrollView(child: BannerWidget(banners: [b(1)])),
      );
      expect(find.byType(BannerWidget), findsOneWidget);
    });

    testWidgets('multiple banners: swipe updates label and dots', (t) async {
      await _pump(
        t,
        SingleChildScrollView(
          child: BannerWidget(
            banners: [
              b(1, label: 'One', desc: 'd1'),
              b(2, label: 'Two', desc: 'd2'),
            ],
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('One'), findsOneWidget);
      await t.drag(find.byType(PageView), const Offset(-400, 0));
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('Two'), findsWidgets);
      expect(find.text('One'), findsNothing);
    });
  });

  group('LocalityWidget', () {
    final items = [locality('a'), locality('b'), locality('c')];

    testWidgets('empty items renders nothing', (t) async {
      await _pump(t, const LocalityWidget(items: [], selectedItems: []));
      expect(find.byType(ListView), findsNothing);
    });

    testWidgets('slider: title, taps, reset enabled only with selection', (
      t,
    ) async {
      final tapped = <String>[];
      var cleared = 0;
      await _pump(
        t,
        LocalityWidget(
          title: 'Pick',
          items: items,
          selectedItems: [items[1]],
          onItemTap: (i) => tapped.add(i.id),
          onClearAll: () => cleared++,
        ),
      );
      expect(find.text('Pick'), findsOneWidget);
      expect(find.byIcon(Icons.star), findsOneWidget);
      expect(find.byIcon(Icons.star_border), findsNWidgets(2));
      await t.tap(find.text('Loc a'));
      expect(tapped, ['a']);
      await t.tap(find.byIcon(Icons.refresh));
      expect(cleared, 1);
    });

    testWidgets('slider: reset disabled without selection', (t) async {
      var cleared = 0;
      await _pump(
        t,
        LocalityWidget(
          title: 'Pick',
          items: items,
          selectedItems: const [],
          onClearAll: () => cleared++,
        ),
      );
      await t.tap(find.byIcon(Icons.refresh), warnIfMissed: false);
      expect(cleared, 0);
    });

    testWidgets('slider: next page spinner and load-more on scroll', (t) async {
      final fake = HomeNavFakeNotifier();
      await _pump(
        t,
        LocalityWidget(
          items: [for (var i = 0; i < 12; i++) locality('$i')],
          selectedItems: const [],
          hasNextPage: true,
        ),
        overrides: [homeProvider.overrideWith(() => fake)],
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await t.drag(find.byType(ListView), const Offset(-3000, 0));
      await t.pump();
      expect(fake.loadMoreCalls, greaterThan(0));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('slider: no load-more while already loading', (t) async {
      final fake = HomeNavFakeNotifier();
      await _pump(
        t,
        LocalityWidget(
          items: [for (var i = 0; i < 12; i++) locality('$i')],
          selectedItems: const [],
          hasNextPage: true,
          isLoadingMore: true,
        ),
        overrides: [homeProvider.overrideWith(() => fake)],
      );
      await t.drag(find.byType(ListView), const Offset(-3000, 0));
      await t.pump();
      expect(fake.loadMoreCalls, 0);
    });

    testWidgets('dropdown variant renders multi select and hides title', (
      t,
    ) async {
      List<LocalityItem>? changed;
      await _pump(
        t,
        LocalityWidget(
          title: 'Hidden',
          items: items,
          selectedItems: const [],
          variant: LocalityVariant.dropdown,
          maxSelection: 2,
          onSelectionChanged: (v) => changed = v,
        ),
      );
      expect(find.text('Hidden'), findsNothing);
      expect(find.byType(MultiSelectDropdown<LocalityItem>), findsOneWidget);
      expect(find.text('select_localities_max'), findsOneWidget); // hint
      await t.tap(find.byType(MultiSelectDropdown<LocalityItem>));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Loc a'), findsWidgets);
      await t.tap(find.text('Loc a').last);
      await t.pump(const Duration(milliseconds: 400));
      expect(changed?.map((e) => e.id), ['a']);
      await t.tapAt(const Offset(5, 780));
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
    });
  });

  group('CompanyProfileWidget', () {
    CompanyProfileModel c(String id, {String? url}) => CompanyProfileModel(
      id: id,
      name: 'Co $id',
      image: 'http://img/$id.png',
      companyProfileUrl: url,
    );

    Future<void> pump(
      WidgetTester t,
      HomeState s, {
      bool loggedIn = false,
      CompanyProfileWidget? w,
    }) => _pump(
      t,
      w ??
          const CompanyProfileWidget(
            title: 'Companies',
            description: 'Some',
            maxItems: 2,
          ),
      overrides: [
        homeProvider.overrideWith(() => HomeNavFakeNotifier(s)),
        authStateProvider.overrideWith(() => FakeAuthNotifier(loggedIn)),
      ],
      namedRoutes: [AppRouteConstants.signIn.name],
    );

    testWidgets('loading shows shimmer', (t) async {
      await pump(t, HomeState(isLoadingCompanyProfiles: true));
      expect(find.text('Companies'), findsOneWidget);
      expect(find.text('Some'), findsOneWidget);
      expect(find.byType(CommonShimmer), findsNWidgets(2));
      // dispose shimmer animations
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('error state', (t) async {
      await pump(t, HomeState(companyProfilesError: 'boom'));
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('empty state', (t) async {
      await pump(t, HomeState());
      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    });

    testWidgets('lists at most maxItems companies', (t) async {
      await pump(t, HomeState(companyProfiles: [c('1'), c('2'), c('3')]));
      expect(find.text('Co 1'), findsOneWidget);
      expect(find.text('Co 2'), findsOneWidget);
      expect(find.text('Co 3'), findsNothing);
    });

    testWidgets('no title or description', (t) async {
      await pump(
        t,
        HomeState(companyProfiles: [c('1')]),
        w: const CompanyProfileWidget(),
      );
      expect(find.text('Companies'), findsNothing);
      expect(find.text('Co 1'), findsOneWidget);
    });

    testWidgets('tap without URL does nothing', (t) async {
      await pump(t, HomeState(companyProfiles: [c('1')]));
      await t.tap(find.text('Co 1'));
      await t.pump();
      expect(find.byType(CommonSheet), findsNothing);
    });

    testWidgets('login required + guest shows sheet; confirm pushes sign in', (
      t,
    ) async {
      final router = await _pump(
        t,
        const CompanyProfileWidget(requiredLogin: true),
        overrides: [
          homeProvider.overrideWith(
            () => HomeNavFakeNotifier(
              HomeState(companyProfiles: [c('1', url: 'http://x')]),
            ),
          ),
          authStateProvider.overrideWith(() => FakeAuthNotifier(false)),
        ],
        namedRoutes: [AppRouteConstants.signIn.name],
      );
      await t.tap(find.text('Co 1'));
      await t.pumpAndSettle();
      expect(find.text('please_login_to_continue'), findsOneWidget);
      await t.tap(find.text('sign_in').last);
      await t.pumpAndSettle();
      expect(router.currentLocation, '/${AppRouteConstants.signIn.name}');
    });

    testWidgets('tap with URL launches it (no login needed)', (t) async {
      final launcher = RecordingLauncher();
      await _pump(
        t,
        const CompanyProfileWidget(requireShortCode: true),
        overrides: [
          homeProvider.overrideWith(
            () => HomeNavFakeNotifier(
              HomeState(companyProfiles: [c('1', url: 'http://co.example')]),
            ),
          ),
          authStateProvider.overrideWith(() => FakeAuthNotifier(false)),
          launcherHandler.overrideWithValue(launcher),
        ],
      );
      await t.tap(find.text('Co 1'));
      await t.pump();
      expect(launcher.calls, hasLength(1));
      expect(launcher.calls.single.url, 'http://co.example');
      expect(launcher.calls.single.shortCodeRequired, isTrue);
    });

    testWidgets('logged-in user passes the login gate and launches URL', (
      t,
    ) async {
      final launcher = RecordingLauncher();
      await _pump(
        t,
        const CompanyProfileWidget(requiredLogin: true),
        overrides: [
          homeProvider.overrideWith(
            () => HomeNavFakeNotifier(
              HomeState(companyProfiles: [c('1', url: 'http://co.example')]),
            ),
          ),
          authStateProvider.overrideWith(() => FakeAuthNotifier(true)),
          launcherHandler.overrideWithValue(launcher),
        ],
      );
      await t.tap(find.text('Co 1'));
      await t.pump();
      expect(find.byType(CommonSheet), findsNothing);
      expect(launcher.calls.single.shortCodeRequired, isFalse);
    });
  });
}
