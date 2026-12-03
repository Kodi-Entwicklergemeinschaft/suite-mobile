import 'package:common_components/src/filters/providers/generic_filter_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('GenericFilterNotifier', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(genericFilterProvider.notifier);
    notifier.selectOption('s1', 'opt1', value: 'val1');
    expect(container.read(genericFilterProvider).getSelection('s1'), 'val1');
    expect(notifier.isSingleOptionSelected('s1', 'val1'), true);
    notifier.toggleOption('s2', 'o1');
    notifier.toggleOption('s2', 'o2');
    expect(notifier.isOptionSelected('s2', 'o1'), true);
    notifier.toggleOption('s2', 'o1');
    expect(notifier.isOptionSelected('s2', 'o1'), false);
    notifier.selectMultiple('s3', ['a', 'b']);
    expect(notifier.isOptionSelected('s3', 'a'), true);
    notifier.clearSection('s1');
    notifier.clearAll();
    expect(notifier.hasSelections(), false);
    expect(notifier.getSelections(), isA<Map>());
  });
}
