import 'package:common_components/src/locality/data/model/get_localities_response_model.dart';
import 'package:common_components/src/locality/data/model/locality_delivery_response_model.dart';
import 'package:common_components/src/locality/data/model/locality_delivery_model.dart';
import 'package:common_components/src/locality/data/model/locality_model.dart';
import 'package:common_components/src/locality/data/service/locality_api_service.dart';
import 'package:common_components/src/locality/data/repo_impl/locality_repo_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

import '../helpers/mocks.dart';

void main() {
  setUpAll(() {
    registerFallbackValue(GetLocalitiesResponseModel());
    registerFallbackValue(LocalityDeliveryResponseModel());
  });

  test('LocalityRepoImpl', () async {
    final mockApi = MockApiHelper();
    final service = LocalityApiService(apiHelper: mockApi);
    final repo = LocalityRepoImpl(service: service);

    final resp = GetLocalitiesResponseModel(
      localities: [LocalityModel(id: '1', name: 'City')],
    );
    when(
      () => mockApi.getRequest<GetLocalitiesResponseModel>(
        path: any(named: 'path'),
        params: any(named: 'params'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(resp));

    final result = await repo.fetchLocalities('slug');
    expect(result.length, 1);

    final dresp = LocalityDeliveryResponseModel(
      delivery: const LocalityDeliveryModel(services: []),
    );
    when(
      () => mockApi.getRequest<LocalityDeliveryResponseModel>(
        path: '/api/app-config/services/slug/children',
        params: {'localityId': '1'},
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(dresp));
    final del = await repo.fetchLocalityDelivery('slug', '1');
    expect(del.services, isEmpty);
  });
}
