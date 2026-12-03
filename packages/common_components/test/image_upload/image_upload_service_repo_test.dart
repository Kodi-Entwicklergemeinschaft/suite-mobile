import 'package:common_components/src/image_upload/data/repo_impl/image_upload_repo_impl.dart';
import 'package:common_components/src/image_upload/data/service/image_upload_service.dart';
import 'package:common_components/src/image_upload/model/request/image_delete_request_model.dart';
import 'package:common_components/src/image_upload/model/response/image_upload_response_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

import '../helpers/mocks.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(ImageDeleteRequestModel());
    registerFallbackValue(ImageUploadResponseModel());
    registerFallbackValue(FormData());
  });

  test('ImageUploadRepo delete', () async {
    final mockApi = MockApiHelper();
    final repo = ImageUploadRepoImpl(
      imageUploadService: ImageUploadService(apiHelper: mockApi),
    );

    final resp = ImageUploadResponseModel(success: true);
    when(
      () => mockApi.deleteRequest<ImageUploadResponseModel>(
        path: any(named: 'path'),
        body: any(named: 'body'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(resp));

    final delRes = await repo.deleteImage(
      ImageDeleteRequestModel(mediaUrl: 'u'),
    );
    var called = false;
    delRes.fold((l) => fail('fail'), (r) {
      called = true;
    });
    expect(called, true);
  });
}
