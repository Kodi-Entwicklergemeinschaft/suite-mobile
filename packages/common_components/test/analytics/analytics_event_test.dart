import 'package:common_components/src/analytics/analytics_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AnalyticsEvent', () {
    const event = AnalyticsEvent(
      category: 'c',
      action: 'a',
      name: 'n',
      value: 1,
    );
    expect(event.category, 'c');
    expect(event.action, 'a');
    expect(event.name, 'n');
    expect(event.value, 1);
  });
}
