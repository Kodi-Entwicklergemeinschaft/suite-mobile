import 'package:common_components/src/poll/model/poll_option_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PollOptionModel', () {
    test('fromJson/toJson round trip', () {
      final json = {
        'id': '1',
        'title': 'Option A',
        'voteCount': 5,
        'votedByMe': true,
      };
      final model = PollOptionModel.fromJson(json);
      expect(model.id, '1');
      expect(model.title, 'Option A');
      expect(model.voteCount, 5);
      expect(model.votedByMe, true);
    });

    test('toJson omits id when null', () {
      final model = PollOptionModel(title: 'New');
      final json = model.toJson();
      expect(json.containsKey('id'), false);
      expect(json['title'], 'New');
    });

    test('toJson includes id when set', () {
      final model = PollOptionModel(id: '2', title: 'Edit');
      final json = model.toJson();
      expect(json['id'], '2');
      expect(json['title'], 'Edit');
    });

    test('copyWith updates title', () {
      final model = PollOptionModel(id: '1', title: 'A');
      final copied = model.copyWith(title: 'B');
      expect(copied.title, 'B');
      expect(copied.id, '1');
    });

    test('fromJson with missing fields', () {
      final model = PollOptionModel.fromJson({});
      expect(model.title, '');
      expect(model.id, null);
      expect(model.voteCount, null);
      expect(model.votedByMe, null);
    });
  });
}
