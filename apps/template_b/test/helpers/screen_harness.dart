import 'dart:async';
import 'dart:io';

import 'package:common_components/common_components.dart'
    show initHyphenation, DefaultResourceLoaderLanguage;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:locale/localizations.dart';
import 'package:template_b/theme_config/presentation/theme_data.dart';
import 'package:theme/theme.dart';

/// One-stop harness for full-screen widget tests.
///
/// Call [initScreenHarness] from `setUpAll`, then use
/// `tester.pumpScreen(MyScreen(), overrides: [...])`.
///
/// What it gives you over `pumpApp`:
///  - the real app theme (all ThemeExtensions) without network font fetches
///  - `'key'.tr` initialised (returns the key)
///  - a GoRouter, so `context.push/pop/go/canPop` work; every route in
///    [stubRoutes] (plus a catch-all) renders a [RouteStub] showing its path
///  - network images answered locally (1x1 png) so Image.network /
///    CachedNetworkImage do not fail
///  - hyphenation engine initialised (needed by `HyphenatedText`)
Future<void> initScreenHarness() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  HttpOverrides.global = _PngHttpOverrides();
  await initHyphenation(DefaultResourceLoaderLanguage.de1996);
}

/// Replaces the screen pushed to a stub route; findable via
/// `find.byKey(ValueKey('route:<path>'))`.
class RouteStub extends StatelessWidget {
  const RouteStub(this.path, {super.key});
  final String path;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(key: ValueKey('route:$path'), child: Text(path)),
  );
}

ThemeData screenTestTheme({Brightness brightness = Brightness.light}) =>
    buildThemeData(
      AppColors.defaultColors,
      brightness,
      const AppFont(fontFamily: 'Roboto'),
    );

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

extension RouterLocation on GoRouter {
  /// Location of the top-most page, including pushed pages.
  String get currentLocation =>
      routerDelegate.currentConfiguration.last.matchedLocation;
}

extension PumpScreen on WidgetTester {
  /// Pumps [screen] at '/' inside a GoRouter. Extra [stubRoutes] (e.g.
  /// '/profile') are registered as [RouteStub]s; any other location also
  /// resolves to a stub, so navigation never throws.
  ///
  /// Returns the router; use `router.currentLocation` to assert navigation
  /// (also after `push`, where `currentConfiguration.uri` stays on the base).
  Future<GoRouter> pumpScreen(
    Widget screen, {
    List<Override> overrides = const [],
    List<String> stubRoutes = const [],
    Brightness brightness = Brightness.light,
    Size surfaceSize = const Size(375, 812),
    bool settle = false,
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
        for (final p in stubRoutes)
          GoRoute(path: p, builder: (_, _) => RouteStub(p)),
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
    if (settle) {
      await pumpAndSettle();
    } else {
      await pump();
    }
    return router;
  }
}

// 1x1 transparent PNG.
final _png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xFF, 0xFF, 0x3F,
  0x00, 0x05, 0xFE, 0x02, 0xFE, 0xA7, 0x35, 0x81, 0x84, 0x00, 0x00, 0x00,
  0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _PngHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _PngClient();
}

class _PngClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation i) => null;

  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _PngRequest();
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _PngRequest();
}

class _PngRequest implements HttpClientRequest {
  @override
  dynamic noSuchMethod(Invocation i) => null;
  @override
  final HttpHeaders headers = _NoHeaders();
  @override
  Future<HttpClientResponse> close() async => _PngResponse();
  @override
  Future<HttpClientResponse> get done async => _PngResponse();
}

class _NoHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _PngResponse extends Stream<List<int>> implements HttpClientResponse {
  @override
  dynamic noSuchMethod(Invocation i) => null;
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _png.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(_png).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
}
