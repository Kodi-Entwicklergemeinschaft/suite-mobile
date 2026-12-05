import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/sub_service/controller/sub_service_search_controller.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

import '../../helpers/provider_container.dart';

ServiceResponseModel svc(String label, {List<ServiceResponseModel>? kids}) =>
    ServiceResponseModel(
      id: label,
      label: label,
      action: kids == null
          ? null
          : ActionResponseModel(
              type: 'service_hub',
              config: ConfigResponseModel(children: kids),
            ),
    );

void main() {
  late ProviderContainer c;
  late Object key;

  SubServiceSearchNotifier notifier() =>
      c.read(subServiceSearchProvider(key).notifier);
  List<String?> labels() =>
      c.read(subServiceSearchProvider(key)).map((e) => e.label).toList();

  setUp(() {
    c = makeContainer();
    key = Object();
    c.listen(subServiceSearchProvider(key), (_, _) {});
  });

  test('initial state is empty', () {
    expect(c.read(subServiceSearchProvider(key)), isEmpty);
  });

  test('seed publishes whole list with empty query', () {
    notifier().seed([svc('A'), svc('B')]);
    expect(labels(), ['A', 'B']);
  });

  test('search filters case-insensitively by label substring', () {
    notifier().seed([svc('Parking'), svc('Waste'), svc('Park Ride')]);
    notifier().search('PARK');
    expect(labels(), ['Parking', 'Park Ride']);
  });

  test('search with no match yields empty list', () {
    notifier().seed([svc('A')]);
    notifier().search('zzz');
    expect(labels(), isEmpty);
  });

  test('clearing the query restores the full list', () {
    notifier().seed([svc('A'), svc('B')]);
    notifier().search('a');
    expect(labels(), ['A']);
    notifier().search('');
    expect(labels(), ['A', 'B']);
  });

  test('search recurses into hub children and flattens matches', () {
    final hub = svc(
      'Mobility',
      kids: [
        svc('Bus'),
        svc('Bike', kids: [svc('E-Bike')]),
      ],
    );
    notifier().seed([hub, svc('Other')]);
    notifier().search('bike');
    expect(labels(), ['Bike', 'E-Bike']);
  });

  test('parent and child both matching are both returned', () {
    notifier().seed([
      svc('Mobility', kids: [svc('Mobility Pass')]),
    ]);
    notifier().search('mobility');
    expect(labels(), ['Mobility', 'Mobility Pass']);
  });

  test('null label never matches a non-empty query', () {
    notifier().seed([ServiceResponseModel(id: 'x')]);
    notifier().search('x');
    expect(labels(), isEmpty);
  });

  test('re-seeding reapplies the current query', () {
    notifier().seed([svc('Alpha'), svc('Beta')]);
    notifier().search('alp');
    notifier().seed([svc('Alpine'), svc('Gamma')]);
    expect(labels(), ['Alpine']);
  });

  test('different instance keys keep independent state', () {
    final other = Object();
    c.listen(subServiceSearchProvider(other), (_, _) {});
    notifier().seed([svc('A')]);
    c.read(subServiceSearchProvider(other).notifier).seed([svc('B'), svc('C')]);
    expect(labels(), ['A']);
    expect(c.read(subServiceSearchProvider(other)).map((e) => e.label), [
      'B',
      'C',
    ]);
  });
}
