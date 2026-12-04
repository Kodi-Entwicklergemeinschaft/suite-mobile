import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

extension PumpApp on WidgetTester {
  /// Pumps [child] inside ProviderScope + ScreenUtilInit + MaterialApp.
  ///
  /// Pass [theme] when the widget under test needs app theme extensions.
  /// Pass [router] to test navigation; otherwise [child] is the home widget.
  Future<void> pumpApp(
    Widget child, {
    List<Override> overrides = const [],
    ThemeData? theme,
    GoRouter? router,
    Size surfaceSize = const Size(375, 812),
  }) async {
    view.physicalSize = surfaceSize;
    view.devicePixelRatio = 1.0;
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
    });

    await pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: ScreenUtilInit(
          designSize: const Size(375, 812),
          minTextAdapt: true,
          builder: (context, _) {
            if (router != null) {
              return MaterialApp.router(theme: theme, routerConfig: router);
            }
            return MaterialApp(
              theme: theme,
              home: Scaffold(body: child),
            );
          },
        ),
      ),
    );
    await pump();
  }
}
