import 'package:common_components/src/handler/action_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class DummyHandler implements ActionHandler<String> {
  String? last;
  @override
  void executeAction(BuildContext context, String data, {String? title}) {
    last = data;
  }
}

void main() {
  testWidgets('ActionHandler execute', (tester) async {
    final handler = DummyHandler();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            handler.executeAction(context, 'test', title: 't');
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(handler.last, 'test');
  });
}
