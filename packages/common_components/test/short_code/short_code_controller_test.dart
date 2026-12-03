import 'package:common_components/src/short_code/controller/controller.dart';
import 'package:common_components/src/short_code/domain/usecase/short_code_usecase.dart';
import 'package:common_components/src/short_code/model/request/short_code_request_model.dart';
import 'package:common_components/src/short_code/model/response/short_code_response_model.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockUsecase extends Mock implements ShortCodeUsecase {}

void main() {
  setUpAll(() {
    registerFallbackValue(ShortCodeRequestModel());
  });

  test('ShortCodeController', () async {
    final usecase = MockUsecase();
    final resp = ShortCodeResponseModel(success: true);
    resp.data = ShortCodeData(ottToken: 'tok');
    when(() => usecase(any())).thenAnswer((_) async => Right(resp));
    final container = ProviderContainer(
      overrides: [shortCodeUseCaseProvider.overrideWithValue(usecase)],
    );
    addTearDown(container.dispose);
    final ctrl = container.read(shortCodeControllerProvider);
    final result = await ctrl.getShortCode();
    result.fold((l) => fail('fail'), (r) => expect(r, 'tok'));
  });
}
