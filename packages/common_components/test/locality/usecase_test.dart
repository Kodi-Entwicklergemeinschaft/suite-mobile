import 'package:common_components/src/locality/data/model/locality_delivery_model.dart';
import 'package:common_components/src/locality/data/model/locality_model.dart';
import 'package:common_components/src/locality/domain/repo/locality_repo.dart';
import 'package:common_components/src/locality/domain/usecase/fetch_localities_usecase.dart';
import 'package:common_components/src/locality/domain/usecase/fetch_locality_delivery_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeRepo implements LocalityRepo {
  @override
  Future<List<LocalityModel>> fetchLocalities(String serviceSlug) async {
    return [LocalityModel(id: '1', name: 'X')];
  }

  @override
  Future<LocalityDeliveryModel> fetchLocalityDelivery(
    String serviceSlug,
    String localityId,
  ) async {
    return const LocalityDeliveryModel(services: []);
  }
}

void main() {
  test('FetchLocalitiesUsecase', () async {
    final uc = FetchLocalitiesUsecase(repo: FakeRepo());
    final res = await uc.call('slug');
    expect(res.length, 1);
  });

  test('FetchLocalityDeliveryUsecase', () async {
    final uc = FetchLocalityDeliveryUsecase(repo: FakeRepo());
    final res = await uc.call('slug', '1');
    expect(res.services, isEmpty);
  });
}
