import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/localizations.dart';
import 'screen_harness.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:mocktail/mocktail.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/fav/domain/repository/fav_repository.dart';
import 'package:theme/theme.dart';
import 'package:template_b/feat/listing/data/models/listing_filter_model.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/data/models/listing_response_model.dart';
import 'package:template_b/feat/listing/data/repositories/listing_repository_impl.dart';
import 'package:template_b/feat/listing/domain/repositories/listing_repository.dart';

class MockListingRepo extends Mock implements ListingRepository {}

/// Registers fallback values needed by `any()` on [ListingFilterModel].
void registerListingUiFallbacks() =>
    registerFallbackValue(ListingFilterModel());

ListingResponseModel listingPage(
  List<ListingModel> items, {
  bool hasNext = false,
  int page = 1,
  int? total,
  bool? separate,
}) => ListingResponseModel(
  items: items,
  meta: ListingMetaModel(
    page: page,
    total: total ?? items.length,
    hasNextPage: hasNext,
  ),
  hasSeparateSections: separate,
);

Override listingRepoOverride(MockListingRepo repo) =>
    listingRepositoryProvider.overrideWithValue(repo);

class FakeAuth extends AuthStateNotifier {
  FakeAuth(this.initial);
  final bool initial;
  @override
  bool build() => initial;
}

Override authOverride(bool loggedIn) =>
    authStateProvider.overrideWith(() => FakeAuth(loggedIn));

void stubGetListings(
  MockListingRepo repo,
  Either<Exception, ListingResponseModel> Function(ListingFilterModel f) fn,
) {
  when(() => repo.getListings(any())).thenAnswer(
    (i) async => fn(i.positionalArguments.first as ListingFilterModel),
  );
}

// ---------------------------------------------------------------------------
// Named-route variant of PumpScreen (the shared harness only registers paths,
// but the listing screens navigate with `pushNamed`).
// ---------------------------------------------------------------------------

class _KeyDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _KeyDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}

/// Extras received by named stub routes, keyed by route name.
class NamedRouteLog {
  final Map<String, Object?> extras = {};
}

extension PumpNamedScreen on WidgetTester {
  /// Like `pumpScreen` but registers each [namedRoutes] entry (name -> path)
  /// as a named [RouteStub], so `context.pushNamed(name)` works. Extras are
  /// recorded in [log].
  Future<GoRouter> pumpNamedScreen(
    Widget screen, {
    List<Override> overrides = const [],
    Map<String, String> namedRoutes = const {},
    NamedRouteLog? log,
    List<RouteBase> extraRoutes = const [],
    Size surfaceSize = const Size(375, 812),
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
        ...extraRoutes,
        for (final e in namedRoutes.entries)
          GoRoute(
            name: e.key,
            path: e.value,
            builder: (_, state) {
              log?.extras[e.key] = state.extra;
              return RouteStub(e.value);
            },
          ),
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
            theme: screenTestTheme(),
            locale: const Locale('en'),
            localizationsDelegates: const [
              _KeyDelegate(),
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

// ---------------------------------------------------------------------------
// Method-channel mocks for plugins used by listing_utils / detail screen.
// ---------------------------------------------------------------------------

/// Recorded invocations of a mocked channel.
class ChannelCalls {
  final List<MethodCall> calls = [];
  List<String> get methods => [for (final c in calls) c.method];
}

/// Mocks the device_calendar plugin. [permitted] controls `hasPermissions`
/// / `requestPermissions`. Calendars list is empty. Cleared on tear-down.
///
/// With [withCalendar] a single writable calendar "c1" exists; [existingEventId]
/// (when set) makes `retrieveEvents` return one event tagged
/// `EventID:<existingEventId>` (i.e. the listing is "already in calendar").
ChannelCalls mockDeviceCalendar({
  bool permitted = true,
  bool withCalendar = false,
  String? existingEventId,
}) {
  final log = ChannelCalls();
  const channel = MethodChannel('plugins.builttoroam.com/device_calendar');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        log.calls.add(call);
        switch (call.method) {
          case 'hasPermissions':
          case 'requestPermissions':
            return permitted;
          case 'retrieveCalendars':
            return withCalendar
                ? '[{"id":"c1","name":"Cal","isReadOnly":false,"isDefault":true}]'
                : '[]';
          case 'retrieveEvents':
            return existingEventId == null
                ? '[]'
                : '[{"eventId":"e1","calendarId":"c1","title":"T",'
                      '"eventDescription":"EventID:$existingEventId",'
                      '"eventStartDate":1700000000000,"eventEndDate":1700003600000}]';
          case 'createOrUpdateEvent':
            return 'new-event-id';
          case 'deleteEvent':
            return true;
          default:
            return null;
        }
      });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );
  return log;
}

/// Mocks share_plus' method channel and records calls.
ChannelCalls mockSharePlus() {
  final log = ChannelCalls();
  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        log.calls.add(call);
        return 'dev.fluttercommunity.plus/share/unavailable';
      });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );
  return log;
}

class MockFavRepo extends Mock implements FavRepository {}

/// Theme with the favourites feature switched on.
Override favouritesEnabledOverride() => appThemeProvider.overrideWithValue(
  const AppTheme(
    colors: AppColors.defaultColors,
    font: AppFont.defaultFont,
    clientSettings: ClientSettings(favourites: FeatureSetting(enable: true)),
  ),
);
