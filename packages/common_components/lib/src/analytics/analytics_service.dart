import 'dart:developer' as dev;

import 'analytics_event.dart';

abstract class AnalyticsService {
  Future<void> logScreenView(String screenName);
  Future<void> logScreenEnd(String screenName);
  Future<void> logEvent(AnalyticsEvent event);

  /// Drops the next [count] `logScreenView` calls instead of sending them.
  ///
  /// Call this right before triggering a rebuild that remounts multiple
  /// screens at once (e.g. `refreshIndexedStack()` after sign-in) — each
  /// remounted screen's own `initState` fires its one-time screen_view,
  /// which floods the analytics log with empty entries for screens the user
  /// didn't actually navigate to. Does not affect `logEvent`/`logScreenEnd`.
  void ignoreScreenViewsFromRebuild(int count);
}

class AnalyticsServiceImpl implements AnalyticsService {
  AnalyticsServiceImpl();

  int _ignoredScreenViews = 0;

  @override
  void ignoreScreenViewsFromRebuild(int count) {
    _ignoredScreenViews = count;
  }

  @override
  Future<void> logScreenView(String screenName) async {
    if (_ignoredScreenViews > 0) {
      _ignoredScreenViews--;
      return;
    }
    dev.log('📲 screen_view: $screenName', name: 'Analytics');
    // ignore: avoid_print
    print('[Analytics] screen_view: $screenName');
  }

  @override
  Future<void> logScreenEnd(String screenName) async {
    dev.log('📴 screen_end: $screenName', name: 'Analytics');
    // ignore: avoid_print
    print('[Analytics] screen_end: $screenName');
  }

  @override
  Future<void> logEvent(AnalyticsEvent event) async {
    dev.log(
      '[Analytics] event: ${event.action} | category: ${event.category} | name: ${event.name}',
      name: 'Analytics',
    );
    // ignore: avoid_print
    print(
      '[Analytics] event: ${event.action} | category: ${event.category} | name: ${event.name}',
    );
  }
}
