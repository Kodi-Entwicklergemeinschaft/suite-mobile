import 'package:common_components/src/locality/data/model/locality_model.dart';
import 'package:common_components/src/locality/state/locality_selection_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LocalityModel', () {
    test('fromJson/toJson round trip', () {
      final json = {
        'id': '1',
        'name': 'City',
        'code': 'C1',
        'image': 'img',
        'sortOrder': 10,
      };
      final model = LocalityModel.fromJson(json);
      expect(model.id, '1');
      expect(model.name, 'City');
      expect(model.code, 'C1');
      expect(model.image, 'img');
      expect(model.sortOrder, 10);
      final out = model.toJson();
      expect(out['id'], '1');
      expect(out['name'], 'City');
    });

    test('equality by id', () {
      final a = LocalityModel(id: '1', name: 'A');
      final b = LocalityModel(id: '1', name: 'B');
      expect(a, equals(b));
    });
  });

  group('LocalitySelectionState', () {
    test('copyWith and clearSelection', () {
      final state = LocalitySelectionState(
        status: LocalitySelectionStatus.initial,
      );
      final state2 = state.copyWith(
        status: LocalitySelectionStatus.loading,
        serviceSlug: 's',
      );
      expect(state2.status, LocalitySelectionStatus.loading);
      expect(state2.serviceSlug, 's');
      final loc = LocalityModel(id: '1', name: 'X');
      final state3 = state2.copyWith(selectedLocation: loc);
      expect(state3.selectedLocation, loc);
      final state4 = state3.copyWith(clearSelection: true);
      expect(state4.selectedLocation, null);
    });
  });
}
