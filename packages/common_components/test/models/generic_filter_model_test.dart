import 'package:common_components/src/filters/models/generic_filter_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FilterOption', () {
    test('copyWith and equality', () {
      final opt = FilterOption(id: '1', label: 'All', value: 'all');
      expect(opt.copyWith(label: 'X').label, 'X');
      final opt2 = FilterOption(id: '1', label: 'All', value: 'all');
      expect(opt, equals(opt2));
    });
  });

  group('FilterSection', () {
    test('copyWith and equality', () {
      final section = FilterSection(
        id: 's1',
        title: 'Category',
        type: FilterType.multiSelect,
        options: [FilterOption(id: '1', label: 'A', value: 'a')],
        allowNone: true,
      );
      final section2 = section.copyWith(title: 'Cat');
      expect(section2.title, 'Cat');
      expect(section, equals(section));
    });
  });

  group('GenericFilterConfig', () {
    test('copyWith and equality', () {
      final config = GenericFilterConfig(sections: []);
      final config2 = config.copyWith(
        sections: [
          FilterSection(
            id: 's',
            title: 't',
            type: FilterType.singleSelect,
            options: [],
          ),
        ],
      );
      expect(config2.sections.length, 1);
      expect(config, equals(config));
    });
  });

  group('GenericFilterState', () {
    test('getSelection, hasSelections, toMap, copyWith, updateSelection', () {
      final state = GenericFilterState(selections: {'s1': 'x'});
      expect(state.getSelection('s1'), 'x');
      expect(state.hasSelections(), true);
      expect(state.toMap()['s1'], 'x');
      final state2 = state.copyWith(selections: {'s2': []});
      expect(state2.hasSelections(), false);
      final state3 = state.updateSelection('s1', ['a', 'b']);
      expect(state3.getSelection('s1'), ['a', 'b']);
      final state4 = state.clearSection('s1');
      expect(state4.selections.containsKey('s1'), false);
      final state5 = state4.clearAll();
      expect(state5.selections.isEmpty, true);
    });
  });
}
