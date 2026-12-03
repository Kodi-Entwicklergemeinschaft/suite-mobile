import 'package:common_components/src/analytics/analytics_event.dart';
import 'package:common_components/src/analytics/analytics_service.dart';
import 'package:common_components/src/analytics/analytics_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAnalyticsService implements AnalyticsService {
  final events = <AnalyticsEvent>[];
  @override
  Future<void> logEvent(AnalyticsEvent event) async {
    events.add(event);
  }

  @override
  Future<void> logScreenView(String screenName) async {}

  @override
  Future<void> logScreenEnd(String screenName) async {}

  @override
  void ignoreScreenViewsFromRebuild(int count) {}
}

void main() {
  test('AnalyticsService interface and provider', () {
    final container = ProviderContainer(
      overrides: [
        analyticsServiceProvider.overrideWithValue(FakeAnalyticsService()),
      ],
    );
    addTearDown(container.dispose);
    final service = container.read(analyticsServiceProvider);
    expect(service, isA<FakeAnalyticsService>());
  });
}
