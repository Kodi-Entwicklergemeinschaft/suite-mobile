import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';
import 'package:matomo_tracker/matomo_tracker.dart';

import 'analytics_event.dart';
import 'analytics_service.dart';

/// [AnalyticsService] backed by the real Matomo tracker.
///
/// All calls are safe regardless of [init]/consent state — this lets the
/// rest of the app call `logScreenView`/`logEvent` unconditionally whether
/// the tenant's analytics config has resolved yet, is disabled, or failed to
/// fetch. Calls made without consent ([setEnabled] false) are dropped; calls
/// made with consent granted but [init] still in flight are queued and
/// flushed once it completes, rather than silently lost.
class MatomoAnalyticsService implements AnalyticsService {
  MatomoAnalyticsService({MatomoTracker? tracker})
      : _tracker = tracker ?? MatomoTracker.instance;

  final MatomoTracker _tracker;
  bool _ready = false;
  int _ignoredScreenViews = 0;

  /// Whether tracking is currently allowed. Distinct from [_ready] (has
  /// `init` ever succeeded) — `init` only needs to run once per app session,
  /// but the user's consent can be revoked/re-granted at any time from
  /// Settings, so `logScreenView`/`logEvent` gate on both.
  bool _enabled = false;

  /// Toggles tracking on/off without tearing down the underlying tracker —
  /// there's nothing in `matomo_tracker` to "uninitialize", so a revoked
  /// consent is enforced here rather than by undoing [init]. Safe to call
  /// before [init] ever runs (e.g. the caller enables, then inits).
  void setEnabled(bool enabled) {
    _enabled = enabled;
    if (!enabled) {
      // Revoked while still mid-warmup (init in flight) — drop anything
      // queued rather than sending events for a consent window the user
      // backed out of before it ever went live.
      _pendingActions.clear();
    } else if (_ready) {
      _flushPending();
    }
  }

  /// Actions queued by [logScreenView]/[logEvent] when consent is granted
  /// but [init] hasn't finished yet — [init] takes a real `await` (tracker
  /// setup), so a call made in that window used to be silently dropped
  /// instead of just delayed. Flushed once [init] completes, in order.
  final List<void Function()> _pendingActions = [];

  void _flushPending() {
    final actions = List<void Function()>.of(_pendingActions);
    _pendingActions.clear();
    for (final action in actions) {
      action();
    }
  }

  /// Custom dimension id/value applied to every subsequent track call.
  ///
  /// TODO(backend): once `/app-config/analytics` returns a real
  /// `userTypeDimensionId`, this should be sourced from that response
  /// instead of a hardcoded call-site constant.
  String? _userTypeDimensionKey;
  String? _userTypeValue;

  /// Placeholder "Page URL" host used only until backend starts returning a
  /// real per-tenant `contentBaseUrl` in `/app-config/analytics` — see
  /// [contentBaseUrl] below. Remove once every tenant's config sends one.
  static const _fallbackContentBaseUrl = 'https://example.com';

  Future<void> init({
    required String url,
    required String siteId,
    String? tokenAuth,
    String? contentBaseUrl,
  }) async {
    if (_ready || _tracker.initialized) return;
    try {
      await _tracker.initialize(
        siteId: siteId,
        // The backend hands back the bare Matomo domain — the tracking
        // endpoint itself is /matomo.php. Without this suffix, hits post to
        // the domain root, which returns 200 without ever reaching Matomo,
        // so nothing shows up in the dashboard despite "successful" sends.
        url: url.replaceFirst(RegExp(r'/?$'), '/matomo.php'),
        // Without this, matomo_tracker falls back to the app's bundle id as
        // the "Page URL" host (e.g. https://com.example.app), which
        // Matomo's dashboard renders as a clickable link that 404s since
        // that's not a real website. Pointing it at a real, reachable URL
        // means those links actually go somewhere instead of dead-ending.
        // Sourced per-tenant from `contentBaseUrl` once backend adds that
        // key to `/app-config/analytics`; falls back to a placeholder until
        // then so every tenant doesn't misreport the same hardcoded domain.
        contentBaseUrl: contentBaseUrl ?? _fallbackContentBaseUrl,
        // Required for matomo_tracker's bulk tracking requests to actually
        // register — without it Matomo accepts the request
        // (`{"status":"success","tracked":1}`) but silently drops the hit.
        tokenAuth: tokenAuth,
        verbosityLevel: kDebugMode ? Level.all : Level.off,
        // BE only wants requests when an action is actually performed —
        // no periodic "still on this screen" heartbeat between them.
        pingInterval: null,
        // Ongoing consent gating happens one layer up, in
        // `_matomoAnalyticsServiceProvider` (app_providers.dart) via
        // [setEnabled] — `init` itself only needs to run once, the first
        // time consent is granted.
      );
      _ready = true;
      if (_enabled) _flushPending();
    } catch (error, stackTrace) {
      dev.log(
        'Matomo init failed: $error',
        name: 'Analytics',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Sets the `userType` (e.g. `admin`/`citizen`) custom dimension applied
  /// to every track call from now on. Safe to call before [init] resolves;
  /// the value is cached and applied once tracking becomes ready.
  void setUserType({required int dimensionId, required String value}) {
    _userTypeDimensionKey = 'dimension$dimensionId';
    _userTypeValue = value;
  }

  Map<String, String>? get _dimensions {
    final key = _userTypeDimensionKey;
    final value = _userTypeValue;
    if (key == null || value == null) return null;
    return {key: value};
  }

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
    if (!_enabled) return;
    void send() => _tracker.trackPageViewWithName(
          actionName: screenName,
          dimensions: _dimensions,
        );
    if (!_ready) {
      _pendingActions.add(send);
      return;
    }
    send();
    // Deliberately not flushing here — matomo_tracker's queue is disk-backed
    // (PersistentQueue) and already drains itself on its own internal timer
    // (~10s, see MatomoTracker.initialize's dequeueInterval). Calling
    // dispatchActions() from every single track call used to force-flush on
    // top of that timer; the two overlapped (dispatchActions() is a no-op
    // while a send is already in flight, per matomo_tracker's internal
    // lock), which reordered/batched events unpredictably and was the cause
    // of events appearing duplicated in the Matomo visit log. Explicit
    // flush is still warranted on app backgrounding — call
    // [flushPendingActions] from a lifecycle hook for that.
  }

  @override
  Future<void> logScreenEnd(String screenName) async {
    // matomo_tracker has no "screen end" concept — Matomo's mobile tracking
    // model is action-based, not session-scoped per screen. Intentional
    // no-op, not an oversight.
  }

  @override
  Future<void> logEvent(AnalyticsEvent event) async {
    if (!_enabled) return;

    void send() => _tracker.trackEvent(
          eventInfo: EventInfo(
            category: event.category,
            action: event.action,
            name: event.name,
            value: event.value,
          ),
          dimensions: _dimensions,
        );
    if (!_ready) {
      _pendingActions.add(send);
      return;
    }
    send();
    // See the comment in [logScreenView] — no per-call flush; the tracker's
    // own timer drains the persistent queue.
  }

  /// Flushes any queued-but-unsent events immediately. Call this from an
  /// app-lifecycle hook (e.g. [AppLifecycleState.paused]) so nothing is
  /// left waiting on the ~10s internal timer when the app backgrounds —
  /// the queue itself is disk-backed, so nothing is lost even without this,
  /// but this reduces the delay before backgrounded events reach Matomo.
  Future<void> flushPendingActions() async {
    if (!_ready) return;
    await _tracker.dispatchActions();
  }
}
