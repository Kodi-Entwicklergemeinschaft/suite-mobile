import 'package:common_components/src/analytics/analytics_event.dart';
import 'package:common_components/src/analytics/matomo_analytics_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matomo_tracker/matomo_tracker.dart';
import 'package:mocktail/mocktail.dart';

class _MockTracker extends Mock implements MatomoTracker {}

const _event = AnalyticsEvent(
  category: 'ui',
  action: 'tap',
  name: 'submit',
  value: 1,
);

void main() {
  late _MockTracker tracker;

  setUpAll(() {
    registerFallbackValue(EventInfo(category: 'c', action: 'a', name: 'n'));
    registerFallbackValue(Level.off);
  });

  setUp(() {
    tracker = _MockTracker();
    when(() => tracker.initialized).thenReturn(false);
    when(
      () => tracker.initialize(
        siteId: any(named: 'siteId'),
        url: any(named: 'url'),
        contentBaseUrl: any(named: 'contentBaseUrl'),
        tokenAuth: any(named: 'tokenAuth'),
        verbosityLevel: any(named: 'verbosityLevel'),
        pingInterval: any(named: 'pingInterval'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => tracker.trackPageViewWithName(
        actionName: any(named: 'actionName'),
        dimensions: any(named: 'dimensions'),
      ),
    ).thenReturn(null);
    when(
      () => tracker.trackEvent(
        eventInfo: any(named: 'eventInfo'),
        dimensions: any(named: 'dimensions'),
      ),
    ).thenReturn(null);
    when(() => tracker.dispatchActions()).thenAnswer((_) async {});
  });

  test('drops calls when disabled', () async {
    final service = MatomoAnalyticsService(tracker: tracker);
    await service.logScreenView('Home');
    await service.logEvent(_event);
    verifyNever(
      () => tracker.trackPageViewWithName(
        actionName: any(named: 'actionName'),
        dimensions: any(named: 'dimensions'),
      ),
    );
    verifyNever(
      () => tracker.trackEvent(
        eventInfo: any(named: 'eventInfo'),
        dimensions: any(named: 'dimensions'),
      ),
    );
  });

  test('queues calls until init completes, then flushes in order', () async {
    final service = MatomoAnalyticsService(tracker: tracker);
    service.setEnabled(true);
    await service.logScreenView('Home');
    await service.logEvent(_event);

    service.setUserType(dimensionId: 2, value: 'citizen');

    await service.init(url: 'https://matomo.example/', siteId: '9');
    verify(
      () => tracker.initialize(
        siteId: '9',
        url: 'https://matomo.example/matomo.php',
        contentBaseUrl: 'https://example.com',
        tokenAuth: null,
        verbosityLevel: any(named: 'verbosityLevel'),
        pingInterval: null,
      ),
    ).called(1);
    verifyInOrder([
      () => tracker.trackPageViewWithName(
            actionName: 'Home',
            dimensions: {'dimension2': 'citizen'},
          ),
      () => tracker.trackEvent(
            eventInfo: any(named: 'eventInfo'),
            dimensions: {'dimension2': 'citizen'},
          ),
    ]);
  });

  test('passes token and content base url', () async {
    final service = MatomoAnalyticsService(tracker: tracker);
    await service.init(
      url: 'https://matomo.example',
      siteId: '4',
      tokenAuth: 'abc',
      contentBaseUrl: 'https://tenant.example',
    );
    verify(
      () => tracker.initialize(
        siteId: '4',
        url: 'https://matomo.example/matomo.php',
        contentBaseUrl: 'https://tenant.example',
        tokenAuth: 'abc',
        verbosityLevel: any(named: 'verbosityLevel'),
        pingInterval: null,
      ),
    ).called(1);
  });

  test('skips init when already initialized', () async {
    when(() => tracker.initialized).thenReturn(true);
    final service = MatomoAnalyticsService(tracker: tracker);
    await service.init(url: 'https://matomo.example', siteId: '1');
    verifyNever(
      () => tracker.initialize(
        siteId: any(named: 'siteId'),
        url: any(named: 'url'),
        contentBaseUrl: any(named: 'contentBaseUrl'),
        tokenAuth: any(named: 'tokenAuth'),
        verbosityLevel: any(named: 'verbosityLevel'),
        pingInterval: any(named: 'pingInterval'),
      ),
    );
  });

  test('survives init failure and keeps queue', () async {
    when(
      () => tracker.initialize(
        siteId: any(named: 'siteId'),
        url: any(named: 'url'),
        contentBaseUrl: any(named: 'contentBaseUrl'),
        tokenAuth: any(named: 'tokenAuth'),
        verbosityLevel: any(named: 'verbosityLevel'),
        pingInterval: any(named: 'pingInterval'),
      ),
    ).thenThrow(Exception('boom'));

    final service = MatomoAnalyticsService(tracker: tracker);
    service.setEnabled(true);
    await service.logScreenView('Home');
    await service.init(url: 'https://matomo.example', siteId: '1');
    verifyNever(
      () => tracker.trackPageViewWithName(
        actionName: any(named: 'actionName'),
        dimensions: any(named: 'dimensions'),
      ),
    );

    service.setEnabled(true);
    verifyNever(
      () => tracker.trackPageViewWithName(
        actionName: any(named: 'actionName'),
        dimensions: any(named: 'dimensions'),
      ),
    );
  });

  test('tracks after init when enabled', () async {
    final service = MatomoAnalyticsService(tracker: tracker);
    service.setEnabled(true);
    await service.init(url: 'https://m.e', siteId: '1');
    await service.logScreenView('Home');
    await service.logEvent(_event);
    verify(
      () => tracker.trackPageViewWithName(actionName: 'Home', dimensions: null),
    ).called(1);
    verify(
      () => tracker.trackEvent(
        eventInfo: any(named: 'eventInfo'),
        dimensions: null,
      ),
    ).called(1);
  });

  test('revoking consent clears pending actions', () async {
    final service = MatomoAnalyticsService(tracker: tracker);
    service.setEnabled(true);
    await service.logScreenView('Home');
    service.setEnabled(false);
    await service.init(url: 'https://m.e', siteId: '1');
    verifyNever(
      () => tracker.trackPageViewWithName(
        actionName: any(named: 'actionName'),
        dimensions: any(named: 'dimensions'),
      ),
    );
  });

  test('ignores the requested number of screen views', () async {
    final service = MatomoAnalyticsService(tracker: tracker);
    service.setEnabled(true);
    await service.init(url: 'https://m.e', siteId: '1');
    service.ignoreScreenViewsFromRebuild(2);
    await service.logScreenView('A');
    await service.logScreenView('B');
    await service.logScreenView('C');
    verifyNever(
      () => tracker.trackPageViewWithName(
        actionName: 'A',
        dimensions: any(named: 'dimensions'),
      ),
    );
    verifyNever(
      () => tracker.trackPageViewWithName(
        actionName: 'B',
        dimensions: any(named: 'dimensions'),
      ),
    );
    verify(
      () => tracker.trackPageViewWithName(
        actionName: 'C',
        dimensions: any(named: 'dimensions'),
      ),
    ).called(1);
  });

  test('screen end is a no-op and flush gated on readiness', () async {
    final service = MatomoAnalyticsService(tracker: tracker);
    service.setEnabled(true);
    await service.logScreenEnd('Home');
    await service.flushPendingActions();
    verifyNever(() => tracker.dispatchActions());

    await service.init(url: 'https://m.e', siteId: '1');
    await service.flushPendingActions();
    verify(() => tracker.dispatchActions()).called(1);
  });
}
