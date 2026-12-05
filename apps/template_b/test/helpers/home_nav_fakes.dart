import 'package:common_components/common_components.dart'
    show AnalyticsEvent, AnalyticsService;
import 'package:common_components/src/handler/launcher_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/localizations.dart';
import 'package:template_b/feat/fav/controller/fav_controller.dart';
import 'package:template_b/feat/fav/state/fav_state.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/listing/controllers/listing_provider.dart';
import 'package:template_b/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_b/feat/listing/state/listing_state.dart';
import 'package:theme/theme.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/home/state/home_state.dart';

import 'screen_harness.dart';

/// Home notifier that never touches the network and records interactions.
class HomeNavFakeNotifier extends HomeNotifier {
  HomeNavFakeNotifier([HomeState? initial]) : _initial = initial ?? HomeState();
  final HomeState _initial;
  int refreshCalls = 0;
  bool? lastRefreshResetLocality;
  int loadMoreCalls = 0;
  int clearCalls = 0;
  final List<String> toggled = [];
  List<LocalityItem>? selected;

  /// Value returned by [toggleLocalitySelection].
  bool toggleResult = true;

  @override
  HomeState build() => _initial;

  @override
  Future<void> refresh({bool resetLocality = false}) async {
    refreshCalls++;
    lastRefreshResetLocality = resetLocality;
  }

  @override
  Future<void> loadMoreLocalities() async => loadMoreCalls++;

  @override
  bool toggleLocalitySelection(String id) {
    toggled.add(id);
    return toggleResult;
  }

  @override
  void setSelectedLocalities(List<LocalityItem> items) => selected = items;

  @override
  void clearLocalitySelection() => clearCalls++;

  void bumpToggleVersion() => state = state.copyWith(
    localityToggleVersion: state.localityToggleVersion + 1,
  );
}

class ExecutedAction {
  ExecutedAction(this.data, this.title, this.emitOpenEvent);
  final dynamic data;
  final String? title;
  final bool emitOpenEvent;
}

/// Records `executeAction` calls instead of navigating/launching.
class RecordingTemplateBHandler implements TemplateBHandler {
  final List<ExecutedAction> calls = [];

  @override
  Future<void> executeAction(
    BuildContext context,
    data, {
    String? title,
    bool emitOpenEvent = true,
    Map<String, dynamic>? navigationContext,
  }) async {
    calls.add(ExecutedAction(data, title, emitOpenEvent));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Override recordingHandlerOverride(RecordingTemplateBHandler h) =>
    templateBHandlerProvider.overrideWithValue(h);

Map<String, dynamic> actionJson(
  String type, {
  String? target,
  Map<String, dynamic>? config,
}) => {'type': type, 'target': ?target, 'config': ?config};

Map<String, dynamic> _item(String id, {Map<String, dynamic>? action}) => {
  'id': id,
  'label': 'Label $id',
  'title': 'Title $id',
  'subtitle': 'Sub $id',
  'image': 'http://img/$id.png',
  'icon': 'http://img/$id-icon.png',
  'slug': 'slug-$id',
  'action': ?action,
};

Map<String, dynamic> homeItem(
  String slug, {
  bool visible = true,
  Map<String, dynamic> data = const {},
  Map<String, dynamic> extra = const {},
}) => {
  'id': 'id-$slug',
  'slug': slug,
  'visible': visible,
  'data': data,
  ...extra,
};

HomeConfigModel buildHomeConfig(List<Map<String, dynamic>> items) =>
    HomeConfigModel(order: const []).fromJson({'home': items});

Map<String, dynamic> inlineItem(String id, {Map<String, dynamic>? action}) =>
    _item(id, action: action);

LocalityItem locality(String id, {String? name}) =>
    LocalityItem(id: id, name: name ?? 'Loc $id', image: 'http://img/$id.png');

/// Like `tester.pumpScreen` but registers *named* routes (needed for
/// `context.pushNamed`). Returns the router.
extension PumpNamedScreen on WidgetTester {
  Future<GoRouter> pumpScreenNamed(
    Widget screen, {
    List<Override> overrides = const [],
    List<String> namedRoutes = const [],
    Size surfaceSize = const Size(375, 812),
    Brightness brightness = Brightness.light,
  }) async {
    view.physicalSize = surfaceSize;
    view.devicePixelRatio = 1.0;
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
    });
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, _) => screen),
        for (final n in namedRoutes)
          GoRoute(name: n, path: '/$n', builder: (_, _) => RouteStub('/$n')),
      ],
      errorBuilder: (_, state) => RouteStub(state.uri.toString()),
    );
    await pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: ScreenUtilInit(
          designSize: const Size(375, 812),
          minTextAdapt: true,
          builder: (context, _) => MaterialApp.router(
            routerConfig: router,
            theme: screenTestTheme(brightness: brightness),
            locale: const Locale('en'),
            localizationsDelegates: const [
              _Delegate(),
              DefaultWidgetsLocalizations.delegate,
              DefaultMaterialLocalizations.delegate,
            ],
            builder: (context, child) {
              initAppLocalizations(context);
              return child ?? const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    await pump();
    return router;
  }
}

class _Delegate extends LocalizationsDelegate<AppLocalizations> {
  const _Delegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalizations> load(Locale locale) =>
      Future.value(AppLocalizations(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}

/// Listing notifier that never loads (renders the empty state).
class HomeNavFakeListingNotifier extends ListingNotifier {
  HomeNavFakeListingNotifier(super.key);
  @override
  ListingState build() => ListingState(filter: ListingFilterModel());
}

/// Overrides the `<slug>_widget` listing providers used by `ListingWidget`.
List<Override> fakeListingOverrides(Iterable<String> slugs) => [
  for (final s in slugs)
    listingProviderFamily(
      '${s}_widget',
    ).overrideWith(() => HomeNavFakeListingNotifier('${s}_widget')),
];

/// Fav controller recording toggles without any network.
class HomeNavFakeFavController extends FavController {
  HomeNavFakeFavController([this.initial = const FavState()]);
  final FavState initial;
  final List<String> toggled = [];
  final List<bool> toggledFrom = [];

  @override
  FavState build() => initial;

  @override
  Future<bool> toggleFavourite(
    BuildContext context,
    String listingId,
    bool currentIsFav,
  ) async {
    toggled.add(listingId);
    toggledFrom.add(currentIsFav);
    return true;
  }
}

AppTheme favouritesEnabledTheme() => const AppTheme(
  colors: AppColors.defaultColors,
  font: AppFont(fontFamily: 'Roboto'),
  clientSettings: ClientSettings(favourites: FeatureSetting(enable: true)),
);

/// Analytics service that records everything it receives.
class RecordingAnalytics implements AnalyticsService {
  final List<AnalyticsEvent> events = [];
  final List<String> screenViews = [];
  final List<int> ignored = [];

  @override
  Future<void> logEvent(AnalyticsEvent event) async => events.add(event);

  @override
  Future<void> logScreenView(String screenName) async =>
      screenViews.add(screenName);

  @override
  Future<void> logScreenEnd(String screenName) async {}

  @override
  void ignoreScreenViewsFromRebuild(int count) => ignored.add(count);
}

class LauncherCall {
  LauncherCall(this.url, this.shortCodeRequired);
  final String url;
  final bool shortCodeRequired;
}

/// Records URL launches instead of opening anything.
class RecordingLauncher implements LauncherHandler {
  final List<LauncherCall> calls = [];

  @override
  void executeAction(
    BuildContext context,
    data, {
    String? title,
    bool shortCodeRequired = false,
  }) => calls.add(LauncherCall(data, shortCodeRequired));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
