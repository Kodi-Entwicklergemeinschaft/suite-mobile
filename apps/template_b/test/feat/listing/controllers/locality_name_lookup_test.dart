import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/home/data/models/get_localities_filter_model.dart';
import 'package:template_b/feat/home/data/models/home_config.dart';
import 'package:template_b/feat/home/service/home_service.dart';
import 'package:template_b/feat/listing/controllers/locality_name_lookup_provider.dart';

import '../../../helpers/provider_container.dart';

class MockHomeService extends Mock implements HomeService {}

class FakeFilter extends Fake implements GetLocalitiesFilterModel {}

void main() {
  late MockHomeService service;
  setUpAll(() => registerFallbackValue(FakeFilter()));
  setUp(() => service = MockHomeService());

  void stub(Either<Exception, LocalityListResponse> r) =>
      when(() => service.getLocalities(any())).thenAnswer((_) async => r);

  group('localityNameLookupProvider', () {
    test(
      'maps id to name, skipping nameless items; requests active limit 100',
      () async {
        stub(
          Right(
            LocalityListResponse(
              items: [
                LocalityItem(id: '1', name: 'A'),
                LocalityItem(id: '2'),
                LocalityItem(id: '3', name: ''),
              ],
            ),
          ),
        );
        final c = makeContainer(
          overrides: [homeServiceProvider.overrideWithValue(service)],
        );
        expect(await c.read(localityNameLookupProvider.future), {'1': 'A'});
        final f =
            verify(() => service.getLocalities(captureAny())).captured.single
                as GetLocalitiesFilterModel;
        expect(f.isActive, isTrue);
        expect(f.limit, 100);
      },
    );

    test('empty map on error', () async {
      stub(Left(Exception('x')));
      final c = makeContainer(
        overrides: [homeServiceProvider.overrideWithValue(service)],
      );
      expect(await c.read(localityNameLookupProvider.future), isEmpty);
    });
  });

  group('selectedLocalityNameProvider', () {
    Future<String?> run(List<LocalityItem> items) async {
      stub(Right(LocalityListResponse(items: items)));
      final c = makeContainer(
        overrides: [homeServiceProvider.overrideWithValue(service)],
      );
      return c.read(selectedLocalityNameProvider.future);
    }

    test('name when exactly one selected', () async {
      expect(
        await run([
          LocalityItem(id: '1', name: 'A', isSelected: true),
          LocalityItem(id: '2', name: 'B'),
        ]),
        'A',
      );
    });

    test('null when zero or several selected', () async {
      expect(await run([LocalityItem(id: '1', name: 'A')]), isNull);
      expect(
        await run([
          LocalityItem(id: '1', name: 'A', isSelected: true),
          LocalityItem(id: '2', name: 'B', isSelected: true),
        ]),
        isNull,
      );
    });

    test('null when selected has empty name; null on error', () async {
      expect(
        await run([LocalityItem(id: '1', name: '', isSelected: true)]),
        isNull,
      );
      stub(Left(Exception('x')));
      final c = makeContainer(
        overrides: [homeServiceProvider.overrideWithValue(service)],
      );
      expect(await c.read(selectedLocalityNameProvider.future), isNull);
    });
  });
}
