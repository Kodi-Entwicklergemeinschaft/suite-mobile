import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:common_components/common_components.dart';
import 'package:template_b/analytics_config/presentation/analytics_config_provider.dart';
import 'package:template_b/analytics_config/presentation/analytics_consent_provider.dart';
import 'package:template_b/analytics_config/presentation/widgets/analytics_consent_dialog.dart';
import 'package:template_b/routes/app_routes.dart';
import 'package:locale/locale.dart';
import 'package:theme/theme.dart';
import 'package:template_b/core/constants/action_constant.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/bottom_navigation/controller/bottom_navigation_controller.dart';
import 'package:template_b/feat/handler/template_b_handler.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/profile/presentation/widgets/profile_logout_listener.dart';
import 'auth_required_nav_screen.dart';
import 'dynamic_bottom_nav_bar.dart';

class BottomNavigation extends BaseStatefulWidget {
  const BottomNavigation({Key? key}) : super(key: key);

  @override
  String get screenName => AppRouteConstants.bottomNavigation.name;

  @override
  ConsumerState<BottomNavigation> createState() => _BottomNavigationState();
}

class _BottomNavigationState extends BaseStatefulWidgetState<BottomNavigation>
    with WidgetsBindingObserver {
  late GlobalKey<ScaffoldState> scaffoldKey;

  /// `BottomNavigation` is rebuilt from scratch (fresh `initState`) on every
  /// `context.goNamed(bottomNavigation)` — cold start AND every successful
  /// sign-in. This flag makes the consent-dialog check run only once per
  /// app process instead of once per navigation, even though re-checking
  /// would have been harmless (the dialog itself is already guarded by the
  /// persisted consent state, never shown twice).
  static bool _hasCheckedAnalyticsConsentThisSession = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(bottomNavigationProvider.notifier).loadConfig(),
    );
    scaffoldKey = GlobalKey<ScaffoldState>();
    WidgetsBinding.instance.addObserver(this);
    if (!_hasCheckedAnalyticsConsentThisSession) {
      _hasCheckedAnalyticsConsentThisSession = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _maybeShowAnalyticsConsentDialog();
      });
    }
  }

  /// Shows the one-time analytics consent prompt if the user has never
  /// answered it AND the tenant actually has analytics enabled on the
  /// backend. There is nothing to consent to if the tenant's Matomo config
  /// is disabled/unreachable (see [AnalyticsConfigRepositoryImpl]) — no
  /// tracking will ever fire either way, so asking is pointless noise.
  /// The decision is final — see [analyticsConsentProvider].
  Future<void> _maybeShowAnalyticsConsentDialog() async {
    if (ref.read(analyticsConsentProvider) != null) return;
    final config = await ref.read(analyticsConfigProvider.future);
    if (!config.isEnabled) return;
    if (!mounted) return;
    AnalyticsConsentDialog.show(
      context,
      onAllow: () async {
        // See the matching comment in SplashScreen's
        // _maybeShowAnalyticsConsentDialog — awaited before popping so the
        // provider is actually updated before any other consent check
        // (including this class's own, on the next sign-in) can race it.
        await ref.read(analyticsConsentProvider.notifier).setConsent(true);
        if (context.mounted) Navigator.of(context).pop();
      },
      onDeny: () async {
        await ref.read(analyticsConsentProvider.notifier).setConsent(false);
        if (context.mounted) Navigator.of(context).pop();
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.paused) {
      // Remove native WKWebView instances from the widget tree so Flutter's
      // Pigeon InstanceManager releases them before the engine shuts down.
      // Without this, force-quit crashes in WebKitLibraryPigeonInternalFinalizer.
      // webview_flutter_wkwebview 3.24.1 added a weak-reference change
      // described as a "potential workaround" for this same engine-shutdown
      // crash (we're pinned to 3.25.1, so it's already included) — not
      // confirmed as a fix. Disabled per product decision: remounting every
      // webview tab on each background/foreground cycle was worse than the
      // (unconfirmed) crash risk. Re-enable if WebKitLibraryPigeonInternal-
      // Finalizer crashes reappear in crash reporting.
      // ref.read(bottomNavigationProvider.notifier).clearWebViewScreens();
      // Nudge any queued-but-unsent analytics events out now rather than
      // waiting on matomo_tracker's own ~10s internal timer, which may not
      // get to run before the app is suspended. The queue is disk-backed,
      // so nothing is lost either way — this only reduces delivery delay.
      final analytics = ref.read(analyticsServiceProvider);
      if (analytics is MatomoAnalyticsService) {
        analytics.flushPendingActions();
      }
    } else if (lifecycleState == AppLifecycleState.resumed) {
      // Paired with the disabled clearWebViewScreens() above — restoring
      // has nothing to re-activate once tabs are no longer torn down on
      // pause, and would otherwise force an unnecessary rebuild here.
      // ref.read(bottomNavigationProvider.notifier).restoreScreens();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onAddListingTap() {
    trackEvent(
      AnalyticsEvent(
        category: 'listing',
        action: 'add_listing_fab_click',
        name: 'bottom_navigation',
      ),
    );
    final isLoggedIn = ref.read(authStateProvider);
    if (!isLoggedIn) {
      showGuestSignInDialog(context);
      return;
    }
    context.pushNamed('add-listing');
  }

  @override
  Widget build(BuildContext context) {
    final bottomNavigationState = ref.watch(bottomNavigationProvider);
    // While the keyboard is open, drop the bottom bar and the docked "+" so the
    // resizing Scaffold doesn't reserve their height on top of the keyboard or
    // lift the "+" onto the page.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final bottomNavigationController = ref.read(
      bottomNavigationProvider.notifier,
    );
    final enableAddListing = ref.watch(appThemeProvider).enableAddListing;

    ref.listen(authStateProvider, (previous, next) {
      if (previous == true && next == false) {
        bottomNavigationController.deactivateWebViewScreens(clearActive: true);
      }
    });
    // listener in case of lanugage change we reload web view so it picked changed language and
    // translated according to app language setting.
    ref.listen(localizationControllerProvider, (previous, next) {
      if (previous != null && previous.languageCode != next.languageCode) {
        bottomNavigationController.deactivateWebViewScreens(clearActive: false);
      }
    });
    // listener in case of locality change we reload web view so it picks up the
    // newly selected locality, same as listing and services screens refresh.
    ref.listen(homeProvider.select((s) => s.localityToggleVersion), (
      previous,
      next,
    ) {
      bottomNavigationController.reloadWebViewScreens();
    });

    // Fallback status bar style for the brief loading/no-config states below,
    // and for any tab screen that doesn't set its own AnnotatedRegion — a
    // nested AnnotatedRegion inside a tab's own screen (or its AppBar) still
    // takes precedence once that tab renders.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: LogoutListener(
        child: PopScope(
          canPop: bottomNavigationState.selectedIndex == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            // A webview tab registers its own PopScope, which fires on the
            // same gesture as this one. Its handler is async (it has to ask
            // the webview whether it has history left), so switching tabs
            // here would land first and yank the user off the page before
            // that resolves. It calls back via onBackPressHandle once it is
            // actually out of history, which is what returns to tab 0.
            final screens = bottomNavigationState.screen;
            final index = bottomNavigationState.selectedIndex;
            if (index < screens.length &&
                screens[index] is CommonWebViewWidget) {
              return;
            }
            bottomNavigationController.setSelectedIndex(0);
          },
          child: Scaffold(
            key: scaffoldKey,
            // Gate the FAB on the bottom-nav config having loaded too, not
            // just on the (separately, earlier-arriving) theme flag — the
            // "+" floats via centerDocked relative to the nav bar, so
            // showing it before that bar exists leaves it floating alone
            // over the loading/no-config body with nothing docked to.
            floatingActionButton:
                (enableAddListing &&
                    !keyboardOpen &&
                    bottomNavigationState
                            .bottomNavigationConfigResponseModel
                            ?.data !=
                        null)
                ? FloatingActionButton(
                    onPressed: _onAddListingTap,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    shape: const CircleBorder(),
                    child: const Icon(Icons.add, color: Colors.white),
                  )
                : null,
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerDocked,
            body: (bottomNavigationState.isLoading)
                ? CommonCircularProgessIndicator()
                : (bottomNavigationState
                          .bottomNavigationConfigResponseModel
                          ?.data ==
                      null)
                ? Center(child: CommonText(titleText: 'no_configuration'.tr))
                : IndexedStack(
                    key: bottomNavigationState.indexedStackKey,
                    index: bottomNavigationState.selectedIndex,
                    children: bottomNavigationState.screen.cast<Widget>(),
                  ),
            bottomNavigationBar:
                (keyboardOpen ||
                    bottomNavigationState
                            .bottomNavigationConfigResponseModel
                            ?.data ==
                        null)
                ? null
                : DynamicBottomNavBar(
                    config: bottomNavigationState.bottomNavBarModel!,
                    onNavItemTapped: (index) {
                      executeOnTap(
                        index,
                        bottomNavigationState,
                        bottomNavigationController,
                      );
                    },
                    currentIndex: bottomNavigationState.selectedIndex,
                    showAddListingNotch: enableAddListing,
                  ),
          ),
        ),
      ),
    );
  }

  executeOnTap(
    int index,
    bottomNavigationState,
    bottomNavigationController,
  ) async {
    final navItem =
        bottomNavigationState.bottomNavigationConfigResponseModel!.data![index];
    final analytics = ref.read(analyticsServiceProvider);
    // Only track when the tab actually changes — re-tapping the tab you're
    // already on isn't a navigation event, and re-sending screen_view/
    // bottom_tab_click/category_click for it would double-count the tap
    // (the events below are otherwise unconditional on every call).
    // Navigation below (setSelectedIndex/activateWebViewScreen) stays
    // unguarded since both are already no-ops on a same-index re-tap.
    final isTabChange = index != bottomNavigationState.selectedIndex;
    if (isTabChange) {
      // `BottomNavigation.screenName` only fires once from its own `initState`
      // (it lives for the whole session — tapping a tab never rebuilds it).
      // Re-send it here so the tap itself is grouped under bottom_navigation,
      // not under whatever screen happened to be tracked most recently.
      analytics.logScreenView(widget.screenName!);
      trackEvent(
        AnalyticsEvent(
          category: 'navigation',
          action: 'bottom_tab_click',
          name: navItem.slug ?? navItem.action?.target ?? '',
        ),
      );
      // BE's Matomo dashboard filter only ranks events whose eventCategory is
      // exactly "Category" or "Service" — bottom_tab_click alone (eventCategory
      // "navigation") never matches it, so tapping a category tab here never
      // showed up as a category on the dashboard even though the same tap from
      // the Quick Actions grid does (see home_mapper.dart). Fire the matching
      // event here too so both entry points to the same category are counted.
      // eventName must be the bare BE-DB slug (no label, no prefix, no UUID)
      // so BE can resolve it to a translated name.
      if (navItem.action?.type == ActionConstant.category.name) {
        trackEvent(
          AnalyticsEvent(
            category: 'Category',
            action: 'click',
            name: navItem.slug ?? '',
          ),
        );
      }
      // Same IndexedStack problem applies to the destination tab: it only
      // fires its own screen_view once, on first mount, not on every switch
      // back to it. Send it now so whatever the user taps next on that tab
      // (e.g. a service card) groups under that tab's screen, not under
      // bottom_navigation.
      final targetScreen = index < bottomNavigationState.screen.length
          ? bottomNavigationState.screen[index]
          : null;
      final targetScreenName = targetScreen is BaseStatefulWidget
          ? targetScreen.screenName
          : null;
      if (targetScreenName != null) analytics.logScreenView(targetScreenName);
    }
    final data = navItem.action;
    if (bottomNavigationState
            .bottomNavigationConfigResponseModel!
            .data![index]
            .action!
            .type ==
        ActionConstant.urlBrowser.name) {
      ref.read(templateBHandlerProvider).executeAction(context, data!);
    } else if (bottomNavigationState
            .bottomNavigationConfigResponseModel!
            .data![index]
            .action!
            .type ==
        ActionConstant.urlWebview.name) {
      if (data.config?.requireLogin != null &&
          data.config?.requireLogin == true) {
        final isLoggedIn = ref.read(authStateProvider);
        if (!isLoggedIn) {
          bottomNavigationController.setSelectedIndex(index);
          return;
        }
      }
      bottomNavigationController.activateWebViewScreen(index);
      bottomNavigationController.setSelectedIndex(index);
    } else {
      bottomNavigationController.setSelectedIndex(index);
    }
  }
}
