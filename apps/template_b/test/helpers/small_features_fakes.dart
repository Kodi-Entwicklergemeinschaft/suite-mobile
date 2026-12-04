import 'package:common_components/common_components.dart'
    show initHyphenation, DefaultResourceLoaderLanguage;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/localizations.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/home/state/home_state.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';

/// Auth notifier that does not touch preferences.
class FakeAuthNotifier extends AuthStateNotifier {
  FakeAuthNotifier([this.initial = false]);
  final bool initial;

  @override
  bool build() => initial;
}

/// Profile notifier that never calls the network.
class FakeProfileNotifier extends ProfileNotifier {
  FakeProfileNotifier([ProfileState? initial])
    : _initial = initial ?? ProfileState();
  final ProfileState _initial;

  @override
  ProfileState build() => _initial;
}

class _KeyL10nDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _KeyL10nDelegate();
  @override
  bool isSupported(Locale locale) => true;
  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>
      false;
}

/// Like `pumpApp` but initialises the `.tr` localization singleton (empty
/// registry, so `'key'.tr == 'key'`). Use for screens that call `.tr`.
extension PumpAppL10n on WidgetTester {
  Future<void> pumpL10n(
    Widget child, {
    List<Override> overrides = const [],
    ThemeData? theme,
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
          builder: (context, _) => MaterialApp(
            theme: theme,
            locale: const Locale('en'),
            localizationsDelegates: const [_KeyL10nDelegate()],
            home: Builder(
              builder: (context) {
                initAppLocalizations(context);
                return Scaffold(body: child);
              },
            ),
          ),
        ),
      ),
    );
    await pump();
  }
}

/// Initialises the hyphenation engine used by `HyphenatedText`
/// (call from `setUpAll`).
Future<void> initTestHyphenation() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await initHyphenation(DefaultResourceLoaderLanguage.de1996);
}

/// Home notifier that never touches the network and records the calls the
/// Services / locality-filter screens make.
class FakeHomeNotifier extends HomeNotifier {
  FakeHomeNotifier([HomeState? initial]) : _initial = initial ?? HomeState();
  final HomeState _initial;
  int loadFilterCalls = 0;
  List<LocalityItem>? appliedLocalities;

  @override
  HomeState build() => _initial;

  @override
  Future<void> loadAllLocalitiesForFilter() async {
    loadFilterCalls++;
  }

  @override
  void setSelectedLocalities(List<LocalityItem> items) {
    appliedLocalities = items;
    state = state.copyWith(selectedLocalityIds: items.map((e) => e.id).toSet());
  }

  void bumpToggleVersion() => state = state.copyWith(
    localityToggleVersion: state.localityToggleVersion + 1,
  );
}

extension PumpAppL10nRouter on WidgetTester {
  /// Router flavour of [pumpL10n] for screens using `context.pop/push`.
  Future<void> pumpL10nRouter(
    GoRouter router, {
    List<Override> overrides = const [],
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
          builder: (context, _) => MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            localizationsDelegates: const [_KeyL10nDelegate()],
            builder: (context, child) {
              initAppLocalizations(context);
              return child ?? const SizedBox();
            },
          ),
        ),
      ),
    );
    await pump();
  }
}
