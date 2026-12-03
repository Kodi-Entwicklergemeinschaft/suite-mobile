import 'package:common_components/src/image_upload/model/response/image_upload_response_model.dart';
import 'package:common_components/src/image_upload/model/request/image_upload_request_model.dart';
import 'package:common_components/src/image_upload/model/request/image_delete_request_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ImageUpload models', () {
    test('ImageUploadResponseModel round trip', () {
      final json = {
        'success': true,
        'data': {'url': 'u', 'key': 'k'},
        'message': 'ok',
        'timestamp': 't',
        'path': 'p',
        'statusCode': 200,
      };
      final m = ImageUploadResponseModel().fromJson(json);
      expect(m.success, true);
      expect(m.data?.url, 'u');
      expect(m.data?.key, 'k');
      final out = m.toJson();
      expect(out['success'], true);
    });

    test('ImageUploadRequestModel', () {
      final m = ImageUploadRequestModel(
        entityType: 'profile',
        mediaType: 'image',
      );
      final out = m.toJson();
      expect(out['entityType'], 'profile');
      final m2 = ImageUploadRequestModel().fromJson({'entityType': 'e'});
      expect(m2.entityType, 'e');
    });

    test('ImageDeleteRequestModel', () {
      final m = ImageDeleteRequestModel(mediaUrl: 'k');
      final out = m.toJson();
      expect(out['mediaUrl'], 'k');
    });
  });
}
