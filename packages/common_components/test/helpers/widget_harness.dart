import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:common_components/common_components.dart'
    show initHyphenation, DefaultResourceLoaderLanguage;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:locale/localizations.dart';
import 'package:theme/theme.dart';

Future<void> initWidgetHarness() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  HttpOverrides.global = _PngHttpOverrides();
  await initHyphenation(DefaultResourceLoaderLanguage.de1996);
}

class RouteStub extends StatelessWidget {
  const RouteStub(this.path, {super.key});
  final String path;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(key: ValueKey('route:$path'), child: Text(path)),
      );
}

class _KeyDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _KeyDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalizations> load(Locale locale) =>
      Future.value(AppLocalizations(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}

extension RouterLocation on GoRouter {
  String get currentLocation =>
      routerDelegate.currentConfiguration.last.matchedLocation;
}

ThemeData _buildTestThemeData() {
  final errorColors = AppErrorColors(
    success: const Color(0xFF4CAF50),
    warning: AppColors.defaultColors.warning,
    error: const Color(0xFFD32F2F),
  );

  final baseTheme = ThemeData.light().textTheme;
  return ThemeData(
    useMaterial3: false,
    scaffoldBackgroundColor: Colors.white,
    primaryColor: AppColors.defaultColors.primary,
    colorScheme: ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.defaultColors.primary,
      onPrimary: AppColors.defaultColors.onPrimary,
      secondary: AppColors.defaultColors.secondary,
      onSecondary: AppColors.defaultColors.lightBackground,
      error: AppColors.defaultColors.error,
      onError: AppColors.defaultColors.error,
      surface: Colors.white,
      onSurface: AppColors.defaultColors.fontDark,
    ),
    textTheme: baseTheme.apply(
      bodyColor: AppColors.defaultColors.fontDark,
      displayColor: AppColors.defaultColors.fontDark,
    ),
    extensions: <ThemeExtension<dynamic>>[
      errorColors,
      AppTextColors(
        normal: AppColors.defaultColors.fontDark,
        inverse: AppColors.defaultColors.fontLight,
      ),
      const AppContainerColors(
        normal: Colors.white,
        inverse: Color(0xFF1F1F1F),
      ),
      AppFeatureColors(
        cardBackground: Colors.white,
        chipBackground: Colors.grey.shade100,
        appBarBorderColor: Colors.grey.shade200,
        descriptionText: Colors.grey.shade700,
        subHeadingText: Colors.grey.shade600,
        disabledText: Colors.grey.shade400,
        activeChipBackground: AppColors.defaultColors.primary,
        activeChipForeground: Colors.white,
      ),
      const AppFontExtension(fontFamily: 'Roboto'),
    ],
  );
}

extension PumpWidgetApp on WidgetTester {
  Future<GoRouter> pumpWidgetApp(
    Widget widget, {
    List<Override> overrides = const [],
    Brightness brightness = Brightness.light,
    Size surfaceSize = const Size(375, 812),
    List<String> stubRoutes = const [],
    List<RouteBase> extraRoutes = const [],
  }) async {
    view.physicalSize = surfaceSize;
    view.devicePixelRatio = 1.0;
    addTearDown(() async {
      // Unmount the tree so overlay/editor widgets (e.g. the multi-select
      // search field) are disposed before the next test starts. Metrics are
      // deliberately not reset here: doing so fires didChangeMetrics against
      // the still-mounted ScreenUtilInit and throws.
      await pumpWidget(const SizedBox.shrink());
      await pump();
    });

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, __) => widget),
        ...extraRoutes,
        for (final p in stubRoutes)
          GoRoute(path: p, builder: (_, __) => RouteStub(p)),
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
            theme: _buildTestThemeData(),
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

final _png = Uint8List.fromList(const [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0xF8,
  0xFF,
  0xFF,
  0x3F,
  0x00,
  0x05,
  0xFE,
  0x02,
  0xFE,
  0xA7,
  0x35,
  0x81,
  0x84,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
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
  }) =>
      Stream<List<int>>.value(_png).listen(
        onData,
        onError: onError,
        onDone: onDone,
        cancelOnError: cancelOnError,
      );
}
