import 'package:common_components/src/widgets/common_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  testWidgets('renders label and hint text', (tester) async {
    await tester.pumpWidgetApp(
      const Scaffold(
        body: CommonTextField(label: 'Email', hintText: 'you@example.com'),
      ),
    );
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('you@example.com'), findsOneWidget);
  });

  testWidgets('forwards typed text through onChanged', (tester) async {
    String? value;
    await tester.pumpWidgetApp(
      Scaffold(
        body: CommonTextField(hintText: 'name', onChanged: (v) => value = v),
      ),
    );
    await tester.enterText(find.byType(TextFormField), 'Ada');
    await tester.pump();
    expect(value, 'Ada');
  });

  testWidgets('clear button clears the controller and notifies', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'hello');
    addTearDown(controller.dispose);
    String? cleared;
    await tester.pumpWidgetApp(
      Scaffold(
        body: CommonTextField(
          controller: controller,
          onChanged: (v) => cleared = v,
        ),
      ),
    );
    expect(find.byIcon(Icons.clear), findsOneWidget);
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(cleared, '');
    expect(find.byIcon(Icons.clear), findsNothing);
  });

  testWidgets('read only hides the clear button', (tester) async {
    final controller = TextEditingController(text: 'fixed');
    addTearDown(controller.dispose);
    await tester.pumpWidgetApp(
      Scaffold(body: CommonTextField(controller: controller, readOnly: true)),
    );
    expect(find.byIcon(Icons.clear), findsNothing);
  });

  testWidgets('validator error is displayed after form validation', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidgetApp(
      Scaffold(
        body: Form(
          key: formKey,
          child: CommonTextField(
            label: 'Name',
            validator: (v) => (v == null || v.isEmpty) ? 'Name required' : null,
          ),
        ),
      ),
    );
    formKey.currentState!.validate();
    await tester.pump();
    expect(find.text('Name required'), findsOneWidget);
  });

  testWidgets('valid input passes validation', (tester) async {
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidgetApp(
      Scaffold(
        body: Form(
          key: formKey,
          child: CommonTextField(
            validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField), 'ok');
    expect(formKey.currentState!.validate(), isTrue);
  });

  testWidgets('onSubmitted and onTap callbacks fire', (tester) async {
    var submitted = '';
    var taps = 0;
    await tester.pumpWidgetApp(
      Scaffold(
        body: CommonTextField(
          hintText: 'search',
          onTap: () => taps++,
          onSubmitted: (v) => submitted = v,
          textInputAction: TextInputAction.done,
        ),
      ),
    );
    await tester.tap(find.byType(TextFormField));
    await tester.pump();
    expect(taps, 1);
    await tester.enterText(find.byType(TextFormField), 'query');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(submitted, 'query');
  });

  testWidgets('prefix and suffix icons are rendered', (tester) async {
    await tester.pumpWidgetApp(
      const Scaffold(
        body: CommonTextField(
          prefixIcon: Icon(Icons.search),
          suffixIcon: Icon(Icons.visibility),
        ),
      ),
    );
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.byIcon(Icons.visibility), findsOneWidget);
  });

  testWidgets('obscure text renders a password field', (tester) async {
    await tester.pumpWidgetApp(
      const Scaffold(body: CommonTextField(obscureText: true)),
    );
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.obscureText, isTrue);
  });

  testWidgets('custom decoration overrides the default one', (tester) async {
    await tester.pumpWidgetApp(
      const Scaffold(
        body: CommonTextField(
          hintText: 'ignored',
          decoration: InputDecoration(hintText: 'custom-hint'),
        ),
      ),
    );
    expect(find.text('custom-hint'), findsOneWidget);
  });
}
