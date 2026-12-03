import 'package:common_components/src/short_code/data/service/short_code_service.dart';
import 'package:common_components/src/short_code/data/repo_impl/short_code_repo_impl.dart';
import 'package:common_components/src/short_code/model/request/short_code_request_model.dart';
import 'package:common_components/src/short_code/model/response/short_code_response_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

import '../helpers/mocks.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(ShortCodeRequestModel());
    registerFallbackValue(ShortCodeResponseModel());
  });

  test('ShortCodeService and Repo', () async {
    final mockApi = MockApiHelper();
    final service = ShortCodeService(apiHelper: mockApi);
    final repo = ShortCodeRepoImpl(shortCodeService: service);

    final resp = ShortCodeResponseModel(success: true);
    resp.data = ShortCodeData(ottToken: 'tok');
    when(
      () => mockApi.postRequest<ShortCodeResponseModel>(
        path: any(named: 'path'),
        body: any(named: 'body'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(resp));

    final result = await service.getShortCode(ShortCodeRequestModel());
    expect(result.isRight(), true);
    final token = await repo.getShortCode(ShortCodeRequestModel());
    token.fold((l) => fail('should not fail'), (r) {
      expect(r.data?.ottToken, 'tok');
    });
  });
}
