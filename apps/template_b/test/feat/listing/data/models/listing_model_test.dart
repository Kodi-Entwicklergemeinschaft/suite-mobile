import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/listing/data/models/enums/moderation_status.dart';
import 'package:template_b/feat/listing/data/models/enums/sort_by.dart';
import 'package:template_b/feat/listing/data/models/enums/sort_order.dart';
import 'package:template_b/feat/listing/data/models/enums/source_type.dart';
import 'package:template_b/feat/listing/data/models/enums/visibility.dart';
import 'package:template_b/feat/listing/data/models/listing_creator_model.dart';
import 'package:template_b/feat/listing/data/models/listing_locality_model.dart';
import 'package:template_b/feat/listing/data/models/listing_media_model.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';
import 'package:template_b/feat/listing/data/models/listing_response_model.dart';
import 'package:template_b/feat/listing/data/models/listing_tag_model.dart';
import 'package:template_b/feat/listing/data/models/listing_upcoming_date_model.dart';
import 'package:template_b/feat/listing/data/models/vote_response_model.dart';

import '../../../../helpers/listing_fixtures.dart';

void main() {
  group('enums', () {
    test('ModerationStatus round trip', () {
      for (final v in ModerationStatus.values) {
        expect(ModerationStatus.fromApiValue(v.toApiValue()), v);
      }
      expect(
        ModerationStatus.changesRequested.toApiValue(),
        'changes_requested',
      );
      expect(ModerationStatus.fromApiValue('bogus'), isNull);
      expect(ModerationStatus.fromApiValue(null), isNull);
    });

    test('Visibility round trip', () {
      for (final v in Visibility.values) {
        expect(Visibility.fromApiValue(v.toApiValue()), v);
      }
      expect(Visibility.tenantOnly.toApiValue(), 'tenant_only');
      expect(Visibility.fromApiValue('x'), isNull);
      expect(Visibility.fromApiValue(null), isNull);
    });

    test('SourceType round trip', () {
      for (final v in SourceType.values) {
        expect(SourceType.fromApiValue(v.toApiValue()), v);
      }
      expect(SourceType.apiImport.toApiValue(), 'api_import');
      expect(SourceType.fromApiValue('x'), isNull);
    });

    test('SortBy / SortOrder', () {
      for (final v in SortBy.values) {
        expect(SortBy.fromApiValue(v.toApiValue()), v);
      }
      expect(SortBy.fromApiValue('nope'), isNull);
      expect(SortBy.fromApiValue(null), isNull);
      expect(SortOrder.fromApiValue('asc'), SortOrder.asc);
      expect(SortOrder.fromApiValue('desc'), SortOrder.desc);
      expect(SortOrder.fromApiValue('up'), isNull);
      expect(SortOrder.desc.toApiValue(), 'desc');
    });
  });

  group('ListingModel', () {
    test('fromJson parses every field', () {
      final m = ListingModel().fromJson(fullListingJson());
      expect(m.id, 'l1');
      expect(m.moderationStatus, ModerationStatus.changesRequested);
      expect(m.visibility, Visibility.tenantOnly);
      expect(m.sourceType, SourceType.apiImport);
      expect(m.geoLat, 49.0);
      expect(m.geoLng, 9.5);
      expect(m.createdByUser!.name, 'Display');
      expect(m.localities!.single.localityId, 'loc1');
      expect(m.tags!.single.slug, 'tag');
      expect(m.media!.single.order, 1);
      expect(m.pollOptions!.single.votedByMe, isTrue);
      expect(m.upcomingDates!.single.startDate, '2026-06-01');
      expect(m.action!.type, 'url_webview');
      expect(m.metadata, {'k': 'v'});
      expect(m.displayLocalityName, 'Town');
    });

    test('unwraps data envelope and reads wrapper fields from root', () {
      final m = ListingModel().fromJson({
        'success': true,
        'statusCode': 200,
        'message': 'ok',
        'data': {'id': 'x', 'title': 'T'},
      });
      expect(m.id, 'x');
      expect(m.success, isTrue);
      expect(m.statusCode, '200');
      expect(m.message, 'ok');
    });

    test('empty json -> all nulls, isEmpty', () {
      final m = ListingModel().fromJson({});
      expect(m.id, isNull);
      expect(m.isEmpty, isTrue);
      expect(m.isNotEmpty, isFalse);
      expect(m.media, isNull);
    });

    test('unknown enum values become null', () {
      final m = ListingModel().fromJson({
        'id': '1',
        'moderationStatus': 'zzz',
        'visibility': 'zzz',
        'sourceType': 'zzz',
      });
      expect(m.moderationStatus, isNull);
      expect(m.visibility, isNull);
      expect(m.sourceType, isNull);
    });

    test('wrong types throw TypeError', () {
      expect(
        () => ListingModel().fromJson({'id': 5}),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => ListingModel().fromJson({'viewCount': 1.5}),
        throwsA(isA<TypeError>()),
      );
    });

    test('isEmpty for empty-string id', () {
      expect(ListingModel(id: '').isEmpty, isTrue);
      expect(ListingModel(id: 'a').isNotEmpty, isTrue);
    });

    test('toJson uses api enum values and round trips', () {
      final m = ListingModel().fromJson(fullListingJson());
      final j = m.toJson();
      expect(j['moderationStatus'], 'changes_requested');
      expect(j['visibility'], 'tenant_only');
      expect(j['sourceType'], 'api_import');
      final again = ListingModel().fromJson(j);
      expect(again.title, m.title);
      expect(again.tags!.single.name, 'Tag');
      expect(again.createdByUser!.id, 'u1');
      expect(again.upcomingDates!.length, 1);
    });

    test('copyWith overrides only given fields', () {
      final m = ListingModel(id: '1', title: 'a', isFavorite: false);
      final c = m.copyWith(isFavorite: true, title: 'b');
      expect(c.id, '1');
      expect(c.title, 'b');
      expect(c.isFavorite, isTrue);
      expect(m.isFavorite, isFalse);
    });

    group('canAddToCalendar', () {
      test('requires flag and a date', () {
        expect(
          ListingModel(addToCalendar: true, eventStart: 'x').canAddToCalendar,
          isTrue,
        );
        expect(
          ListingModel(
            addToCalendar: true,
            upcomingDates: [ListingUpcomingDateModel(startDate: 's')],
          ).canAddToCalendar,
          isTrue,
        );
        expect(ListingModel(addToCalendar: true).canAddToCalendar, isFalse);
        expect(
          ListingModel(addToCalendar: true, eventStart: '').canAddToCalendar,
          isFalse,
        );
        expect(
          ListingModel(addToCalendar: false, eventStart: 'x').canAddToCalendar,
          isFalse,
        );
        expect(ListingModel(eventStart: 'x').canAddToCalendar, isFalse);
      });
    });
  });

  group('sub models', () {
    test('ListingCreatorModel.name falls back to username', () {
      expect(ListingCreatorModel(username: 'u', displayName: 'D').name, 'D');
      expect(ListingCreatorModel(username: 'u', displayName: '').name, 'u');
      expect(ListingCreatorModel(username: 'u').name, 'u');
      expect(ListingCreatorModel().name, isNull);
    });

    test('ListingCreatorModel json', () {
      final c = ListingCreatorModel().fromJson({
        'id': '1',
        'username': 'u',
        'isOrganizer': true,
      });
      expect(c.isOrganizer, isTrue);
      expect(c.toJson()['id'], '1');
      expect(c.isFollowing, isNull);
    });

    test('ListingLocalityModel / UpcomingDate json', () {
      final l = ListingLocalityModel().fromJson({
        'localityId': 'a',
        'isActive': false,
      });
      expect(l.toJson(), {'localityId': 'a', 'isActive': false});
      final d = ListingUpcomingDateModel().fromJson({'startDate': 's'});
      expect(d.toJson(), {'startDate': 's', 'endDate': null});
    });

    test('ListingTagModel json and copyWith', () {
      final t = ListingTagModel().fromJson({
        'id': '1',
        'name': 'n',
        'color': 'c',
      });
      expect(t.toJson()['color'], 'c');
      final c = t.copyWith(name: 'm');
      expect(c.name, 'm');
      expect(c.id, '1');
    });

    test('ListingMediaModel json and copyWith', () {
      final m = ListingMediaModel().fromJson({
        'id': '1',
        'url': 'u',
        'order': 2,
        'altText': 'a',
      });
      expect(m.toJson()['order'], 2);
      expect(m.copyWith(url: 'z').url, 'z');
      expect(m.copyWith(url: 'z').altText, 'a');
    });

    test('VoteResponseModel parses wrapped and unwrapped', () {
      final wrapped = VoteResponseModel().fromJson({
        'data': {
          'pollOptions': [
            {'id': 'a', 'title': 'A', 'voteCount': 1},
          ],
        },
      });
      expect(wrapped.pollOptions!.single.title, 'A');
      final bare = VoteResponseModel().fromJson({
        'pollOptions': [
          {'title': 'B'},
        ],
      });
      expect(bare.pollOptions!.single.title, 'B');
      expect(VoteResponseModel().fromJson({}).pollOptions, isNull);
      expect(wrapped.toJson()['pollOptions'], isA<List>());
    });
  });

  group('ListingResponseModel', () {
    test('parses items and meta', () {
      final r = ListingResponseModel().fromJson(
        listingsPageJson(hasNext: true),
      );
      expect(r.items!.length, 2);
      expect(r.total, 5);
      expect(r.page, 1);
      expect(r.totalPages, 3);
      expect(r.hasNextPage, isTrue);
      expect(r.hasPreviousPage, isFalse);
      expect(r.isNotEmpty, isTrue);
      expect(r.statusCode, '200');
    });

    test('flat pagination fields without meta', () {
      final r = ListingResponseModel().fromJson({
        'data': {
          'items': [],
          'page': 1,
          'limit': 10,
          'total': 0,
          'totalPages': 2,
        },
      });
      expect(r.page, 1);
      expect(r.hasNextPage, isTrue, reason: 'derived from page < totalPages');
      expect(r.isEmpty, isTrue);
    });

    test('empty json is safe', () {
      final r = ListingResponseModel().fromJson({});
      expect(r.items, isNull);
      expect(r.isEmpty, isTrue);
      expect(r.hasNextPage, isFalse);
      expect(r.hasPreviousPage, isFalse);
      expect(r.total, isNull);
    });

    test('hasPreviousPage derived from page', () {
      expect(
        ListingResponseModel(meta: ListingMetaModel(page: 3)).hasPreviousPage,
        isTrue,
      );
      expect(
        ListingResponseModel(meta: ListingMetaModel(page: 1)).hasPreviousPage,
        isFalse,
      );
    });

    test('toJson / copyWith', () {
      final r = ListingResponseModel().fromJson(listingsPageJson());
      expect((r.toJson()['items'] as List).length, 2);
      expect((r.toJson()['meta'] as Map)['page'], 1);
      final c = r.copyWith(items: []);
      expect(c.items, isEmpty);
      expect(c.meta!.total, 5);
    });

    test('ListingMetaModel json', () {
      final m = ListingMetaModel().fromJson({
        'page': 1,
        'limit': 2,
        'total': 3,
        'totalPages': 4,
        'hasNextPage': true,
        'hasPreviousPage': false,
      });
      expect(m.toJson()['totalPages'], 4);
      expect(m.hasNextPage, isTrue);
    });
  });
}
