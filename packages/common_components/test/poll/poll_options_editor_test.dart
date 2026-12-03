import 'package:common_components/src/poll/model/poll_option_model.dart';
import 'package:common_components/src/poll/widgets/poll_options_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/widget_harness.dart';

void main() {
  setUpAll(() async {
    await initWidgetHarness();
  });

  Widget host({
    List<PollOptionModel> initial = const [],
    ValueChanged<List<PollOptionModel>>? onChanged,
    int maxOptions = 10,
    String? hint,
    String? addLabel,
  }) {
    return Scaffold(
      body: SingleChildScrollView(
        child: PollOptionsEditor(
          initialOptions: initial,
          maxOptions: maxOptions,
          optionHintText: hint,
          addOptionLabel: addLabel,
          onChanged: onChanged ?? (_) {},
        ),
      ),
    );
  }

  testWidgets('seeds one field per option', (tester) async {
    await tester.pumpWidgetApp(
      host(
        initial: const [
          PollOptionModel(title: 'Red'),
          PollOptionModel(title: 'Blue'),
        ],
      ),
    );
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Red'), findsOneWidget);
    expect(find.text('Blue'), findsOneWidget);
    expect(find.text('Add option'), findsOneWidget);
  });

  testWidgets('removing an option updates the fields and notifies', (
    tester,
  ) async {
    List<PollOptionModel>? changed;
    await tester.pumpWidgetApp(
      host(
        initial: const [
          PollOptionModel(title: 'Red'),
          PollOptionModel(title: 'Blue'),
        ],
        onChanged: (value) => changed = value,
      ),
    );
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.text('Red'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    expect(changed, isNotNull);
    expect(changed!.map((o) => o.title), ['Blue']);
  });

  testWidgets('adding an option appends a blank field and notifies', (
    tester,
  ) async {
    List<PollOptionModel>? changed;
    await tester.pumpWidgetApp(
      host(
        initial: const [PollOptionModel(title: 'Red')],
        onChanged: (value) => changed = value,
      ),
    );
    await tester.tap(find.text('Add option'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    expect(changed!.length, 2);
    expect(changed!.last.title, '');
  });

  testWidgets('editing a field notifies with the new title', (tester) async {
    List<PollOptionModel>? changed;
    await tester.pumpWidgetApp(
      host(
        initial: const [PollOptionModel(id: '1', title: 'Red')],
        onChanged: (value) => changed = value,
      ),
    );
    await tester.enterText(find.byType(TextField).first, 'Crimson');
    await tester.pumpAndSettle();
    expect(changed!.single.id, '1');
    expect(changed!.single.title, 'Crimson');
  });

  testWidgets('hides the add action once the cap is reached', (tester) async {
    await tester.pumpWidgetApp(
      host(
        initial: const [
          PollOptionModel(title: 'Red'),
          PollOptionModel(title: 'Blue'),
        ],
        maxOptions: 2,
      ),
    );
    expect(find.text('Add option'), findsNothing);
  });

  testWidgets('uses custom hint and add label', (tester) async {
    await tester.pumpWidgetApp(
      host(
        initial: const [PollOptionModel(title: '')],
        hint: 'Choice',
        addLabel: 'Add more',
      ),
    );
    expect(find.text('Choice'), findsOneWidget);
    expect(find.text('Add more'), findsOneWidget);
  });

  group('PollOptionModel', () {
    test('fromJson parses every field', () {
      final model = PollOptionModel.fromJson(const {
        'id': 7,
        'title': 'Yes',
        'voteCount': 3,
        'votedByMe': true,
      });
      expect(model.id, '7');
      expect(model.title, 'Yes');
      expect(model.voteCount, 3);
      expect(model.votedByMe, isTrue);
    });

    test('fromJson tolerates missing values', () {
      final model = PollOptionModel.fromJson(const {});
      expect(model.id, isNull);
      expect(model.title, '');
      expect(model.voteCount, isNull);
      expect(model.votedByMe, isNull);
    });

    test('toJson includes the id only for existing options', () {
      expect(const PollOptionModel(title: 'New').toJson(), {'title': 'New'});
      expect(const PollOptionModel(id: '9', title: 'Old').toJson(), {
        'id': '9',
        'title': 'Old',
      });
    });

    test('copyWith keeps identity and other fields', () {
      const original = PollOptionModel(
        id: '1',
        title: 'A',
        voteCount: 5,
        votedByMe: true,
      );
      final copy = original.copyWith(title: 'B');
      expect(copy.id, '1');
      expect(copy.title, 'B');
      expect(copy.voteCount, 5);
      expect(copy.votedByMe, isTrue);
      expect(original.copyWith().title, 'A');
    });
  });
}
