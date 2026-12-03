import 'package:common_components/src/filters/models/generic_filter_model.dart';
import 'package:common_components/src/filters/providers/generic_filter_provider.dart';
import 'package:common_components/src/filters/widgets/generic_filter_page.dart';
import 'package:common_components/src/filters/widgets/multi_select_section.dart';
import 'package:common_components/src/filters/widgets/single_select_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:locale/translation_registry.dart';

import '../helpers/provider_container.dart';
import '../helpers/widget_harness.dart';

const _single = FilterSection(
  id: 'type',
  title: 'Type',
  type: FilterType.singleSelect,
  options: [
    FilterOption(id: 'car', label: 'Car', value: 'car'),
    FilterOption(id: 'suv', label: 'SUV', value: 'suv'),
  ],
);

const _multi = FilterSection(
  id: 'features',
  title: 'Features',
  type: FilterType.multiSelect,
  options: [
    FilterOption(id: 'ac', label: 'AC', value: 'ac'),
    FilterOption(id: 'nav', label: 'Navigation', value: 'nav'),
  ],
);

const _dateRange = FilterSection(
  id: 'dates',
  title: 'Dates',
  type: FilterType.dateRange,
  options: [],
);

void main() {
  setUpAll(() async {
    TranslationRegistry.instance.registerTranslations('en', const {
      'filter': 'Filter',
      'clear_filter': 'Clear',
      'apply_filter': 'Apply',
    });
    await initWidgetHarness();
  });

  group('models', () {
    test('FilterOption equality and copyWith', () {
      const a = FilterOption(id: '1', label: 'One', value: 1);
      expect(a, const FilterOption(id: '1', label: 'One', value: 1));
      expect(a, isNot(const FilterOption(id: '2', label: 'One', value: 1)));
      expect(a.copyWith(label: 'Two').label, 'Two');
      expect(a.copyWith().id, '1');
      expect(a.hashCode, isA<int>());
    });

    test('FilterSection equality and copyWith', () {
      expect(_single, _single.copyWith());
      expect(_single, isNot(_multi));
      expect(_single.copyWith(title: 'Kind').title, 'Kind');
      expect(_single.hashCode, isA<int>());
    });

    test('GenericFilterConfig equality and copyWith', () {
      const config = GenericFilterConfig(sections: [_single]);
      expect(config, const GenericFilterConfig(sections: [_single]));
      expect(config, isNot(const GenericFilterConfig(sections: [_multi])));
      expect(config.copyWith().sections.length, 1);
      expect(config.hashCode, isA<int>());
    });

    test('GenericFilterState exposes and mutates selections', () {
      const empty = GenericFilterState();
      expect(empty.getSelection('type'), isNull);
      expect(empty.hasSelections(), isFalse);

      final one = empty.updateSelection('type', 'car');
      expect(one.getSelection('type'), 'car');
      expect(one.hasSelections(), isTrue);

      final two = one.updateSelection('features', ['ac']);
      expect(two.toMap(), {
        'type': 'car',
        'features': ['ac'],
      });

      final removed = two.updateSelection('features', <String>[]);
      expect(removed.getSelection('features'), isNull);

      final cleared = two.clearSection('type');
      expect(cleared.getSelection('type'), isNull);
      expect(cleared.getSelection('features'), ['ac']);

      expect(two.clearAll(), const GenericFilterState());
      expect(two.copyWith().toMap(), two.toMap());
      expect(two.hashCode, isA<int>());
      expect(two, two.copyWith());
    });

    test('hasSelections ignores empty values', () {
      expect(
        const GenericFilterState(
          selections: {'a': '', 'b': <String>[]},
        ).hasSelections(),
        isFalse,
      );
      expect(
        const GenericFilterState(selections: {'a': null}).hasSelections(),
        isFalse,
      );
    });
  });

  group('notifier', () {
    ProviderContainer container() {
      final c = makeContainer();
      c.listen(genericFilterProvider, (_, __) {});
      return c;
    }

    test('select and toggle options', () {
      final c = container();
      final notifier = c.read(genericFilterProvider.notifier);
      notifier.selectOption('type', 'suv', value: 'suv');
      expect(c.read(genericFilterProvider).getSelection('type'), 'suv');
      expect(notifier.isSingleOptionSelected('type', 'suv'), isTrue);
      expect(notifier.isSingleOptionSelected('type', 'car'), isFalse);

      notifier.toggleOption('features', 'ac');
      notifier.toggleOption('features', 'nav');
      expect(c.read(genericFilterProvider).getSelection('features'), [
        'ac',
        'nav',
      ]);
      expect(notifier.isOptionSelected('features', 'ac'), isTrue);
      notifier.toggleOption('features', 'ac');
      expect(c.read(genericFilterProvider).getSelection('features'), ['nav']);
      notifier.toggleOption('features', 'nav');
      expect(c.read(genericFilterProvider).getSelection('features'), isNull);
    });

    test('selectOption falls back to the option id', () {
      final c = container();
      c.read(genericFilterProvider.notifier).selectOption('type', 'car');
      expect(c.read(genericFilterProvider).getSelection('type'), 'car');
    });

    test('selectMultiple replaces the current list', () {
      final c = container();
      final notifier = c.read(genericFilterProvider.notifier);
      notifier.selectMultiple('features', ['ac', 'nav']);
      expect(c.read(genericFilterProvider).getSelection('features'), [
        'ac',
        'nav',
      ]);
      notifier.selectMultiple('features', []);
      expect(c.read(genericFilterProvider).getSelection('features'), isNull);
    });

    test('clearSection, clearAll, hasSelections and getSelections', () {
      final c = container();
      final notifier = c.read(genericFilterProvider.notifier);
      expect(notifier.hasSelections(), isFalse);
      notifier.selectOption('type', 'car');
      notifier.toggleOption('features', 'ac');
      expect(notifier.hasSelections(), isTrue);
      expect(notifier.getSelections(), {
        'type': 'car',
        'features': ['ac'],
      });
      notifier.clearSection('type');
      expect(c.read(genericFilterProvider).getSelection('type'), isNull);
      notifier.clearAll();
      expect(notifier.hasSelections(), isFalse);
    });

    test('isOptionSelected is false for non-list selections', () {
      final c = container();
      final notifier = c.read(genericFilterProvider.notifier);
      notifier.selectOption('type', 'car');
      expect(notifier.isOptionSelected('type', 'car'), isFalse);
    });
  });

  group('sections', () {
    testWidgets('SingleSelectSection marks the selection', (tester) async {
      String? selected;
      await tester.pumpWidgetApp(
        Scaffold(
          body: SingleSelectSection(
            section: _single,
            selectedOptionId: 'car',
            onSelect: (id, {value}) => selected = id,
          ),
        ),
      );
      expect(find.text('Type'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      await tester.tap(find.text('SUV'));
      expect(selected, 'suv');
    });

    testWidgets('MultiSelectSection marks selections and toggles', (
      tester,
    ) async {
      final toggled = <String>[];
      await tester.pumpWidgetApp(
        Scaffold(
          body: MultiSelectSection(
            section: _multi,
            selectedOptionIds: const ['ac'],
            onToggle: toggled.add,
          ),
        ),
      );
      expect(find.text('Features'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      await tester.tap(find.text('Navigation'));
      expect(toggled, ['nav']);
    });
  });

  group('GenericFilterPage', () {
    const config = GenericFilterConfig(sections: [_single, _multi, _dateRange]);

    Future<Future<GenericFilterState?>> pumpPage(
      WidgetTester tester, {
      required void Function(GenericFilterState) onApply,
      VoidCallback? onClear,
    }) async {
      final router = await tester.pumpWidgetApp(
        const SizedBox(),
        extraRoutes: [
          GoRoute(
            path: '/filters',
            builder: (_, __) => GenericFilterPage(
              config: config,
              onApply: onApply,
              onClear: onClear,
            ),
          ),
        ],
      );
      final result = router.push<GenericFilterState>('/filters');
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('renders sections and applies selections', (tester) async {
      GenericFilterState? applied;
      final result = await pumpPage(tester, onApply: (s) => applied = s);
      expect(find.text('Filter'), findsOneWidget);
      expect(find.text('Type'), findsOneWidget);
      expect(find.text('Features'), findsOneWidget);

      await tester.tap(find.text('SUV'));
      await tester.pump();
      await tester.tap(find.text('AC'));
      await tester.pump();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(applied!.getSelection('type'), 'suv');
      expect(applied!.getSelection('features'), ['ac']);
      expect(await result, applied);
    });

    testWidgets('clear resets selections and notifies', (tester) async {
      var cleared = 0;
      await pumpPage(tester, onApply: (_) {}, onClear: () => cleared++);
      await tester.tap(find.text('SUV'));
      await tester.pump();
      expect(find.byIcon(Icons.check), findsOneWidget);
      await tester.tap(find.text('Clear'));
      await tester.pump();
      expect(cleared, 1);
      expect(find.byIcon(Icons.check), findsNothing);
    });
  });
}
