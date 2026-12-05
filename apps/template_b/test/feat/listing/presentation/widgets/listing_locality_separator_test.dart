import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/presentation/widgets/listing_locality_separator.dart';

import '../../../../helpers/screen_harness.dart';

ListingModel _l(bool? preferred) =>
    ListingModel(id: 'x', isFromPreferredLocality: preferred);

void main() {
  setUpAll(initScreenHarness);

  group('computeLocalitySeparator', () {
    test('none unless hasSeparateSections is true and items exist', () {
      expect(
        computeLocalitySeparator([_l(true)], null),
        same(LocalitySeparatorInfo.none),
      );
      expect(
        computeLocalitySeparator([_l(true)], false),
        same(LocalitySeparatorInfo.none),
      );
      expect(
        computeLocalitySeparator(const [], true),
        same(LocalitySeparatorInfo.none),
      );
    });

    test('first item not preferred -> empty message + nearby at 0', () {
      final i = computeLocalitySeparator([_l(false), _l(null)], true);
      expect(i.showEmptyPreferredMessage, isTrue);
      expect(i.dividerBeforeIndex, 0);
      expect(i.localDividerBeforeIndex, isNull);
    });

    test('transition index found', () {
      final i = computeLocalitySeparator([_l(true), _l(true), _l(false)], true);
      expect(i.showEmptyPreferredMessage, isFalse);
      expect(i.localDividerBeforeIndex, 0);
      expect(i.dividerBeforeIndex, 2);
    });

    test('all preferred -> no nearby divider', () {
      final i = computeLocalitySeparator([_l(true), _l(true)], true);
      expect(i.localDividerBeforeIndex, 0);
      expect(i.dividerBeforeIndex, isNull);
    });
  });

  group('buildListingRowWithLocalitySeparator', () {
    const item = SizedBox(key: ValueKey('item'));

    testWidgets('returns bare item when no separator applies', (tester) async {
      final w = buildListingRowWithLocalitySeparator(
        separatorInfo: LocalitySeparatorInfo.none,
        index: 3,
        itemWidget: item,
      );
      expect(w, same(item));
    });

    testWidgets('wraps with message + nearby divider at index 0', (
      tester,
    ) async {
      await tester.pumpScreen(
        Scaffold(
          body: buildListingRowWithLocalitySeparator(
            separatorInfo: computeLocalitySeparator([_l(false)], true),
            index: 0,
            itemWidget: item,
          ),
        ),
      );
      expect(find.byType(NoPreferredLocalityMessage), findsOneWidget);
      expect(find.text('noPreferredLocalityListings'), findsOneWidget);
      expect(find.byType(NearbyListingsDivider), findsOneWidget);
      expect(find.text('nearbyListingsLabel'), findsOneWidget);
      expect(find.byType(LocalListingsDivider), findsNothing);
      expect(find.byKey(const ValueKey('item')), findsOneWidget);
    });

    testWidgets('local divider at 0 and nearby divider later', (tester) async {
      final info = computeLocalitySeparator([_l(true), _l(false)], true);
      await tester.pumpScreen(
        Scaffold(
          body: Column(
            children: [
              buildListingRowWithLocalitySeparator(
                separatorInfo: info,
                index: 0,
                itemWidget: item,
              ),
              buildListingRowWithLocalitySeparator(
                separatorInfo: info,
                index: 1,
                itemWidget: const SizedBox(key: ValueKey('item2')),
              ),
            ],
          ),
        ),
      );
      expect(find.text('localListingsLabel'), findsOneWidget);
      expect(find.text('nearbyListingsLabel'), findsOneWidget);
      expect(find.byType(NoPreferredLocalityMessage), findsNothing);
    });
  });
}
