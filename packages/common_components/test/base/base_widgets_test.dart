import 'package:common_components/src/base/base_stateless_widget.dart';
import 'package:common_components/src/base/base_stateful_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

class TestStateless extends BaseStatelessWidget {
  const TestStateless({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Text('hello');
  }
}

class TestStateful extends BaseStatefulWidget {
  const TestStateful({super.key});
  @override
  ConsumerState<TestStateful> createState() => _TestStatefulState();
}

class _TestStatefulState extends BaseStatefulWidgetState<TestStateful> {
  @override
  Widget build(BuildContext context) {
    return const Text('world');
  }
}

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('BaseStatelessWidget', (tester) async {
    await tester.pumpWidgetApp(const TestStateless());
    expect(find.text('hello'), findsOneWidget);
  });

  testWidgets('BaseStatefulWidget', (tester) async {
    await tester.pumpWidgetApp(const TestStateful());
    expect(find.text('world'), findsOneWidget);
  });
}
