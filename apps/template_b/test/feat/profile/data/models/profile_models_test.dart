import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/profile/data/models/city_languages_model.dart';
import 'package:template_b/feat/profile/data/models/edit_profile_request_model.dart';
import 'package:template_b/feat/profile/data/models/faq_model.dart';
import 'package:template_b/feat/profile/data/models/language_preference_model.dart';
import 'package:template_b/feat/profile/data/models/notification_prefs_model.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/data/models/profile_page_config_model.dart';

void main() {
  group('ProfileModel', () {
    final json = {
      'success': true,
      'message': 'ok',
      'statusCode': 200,
      'data': {
        'id': 'u1',
        'username': 'john',
        'firstName': 'John',
        'lastName': 'Doe',
        'displayName': 'Johnny',
        'email': 'j@d.com',
        'avatar': 'http://a/img.png',
        'isActive': true,
        'role': 'user',
        'createdAt': '2024-01-02T03:04:05.000Z',
      },
    };

    test('parses wrapped data, avatar alias and wrapper fields', () {
      final m = ProfileModel().fromJson(json);
      expect(m.id, 'u1');
      expect(m.avatarUrl, 'http://a/img.png');
      expect(m.success, true);
      expect(m.statusCode, '200');
      expect(m.createdAt, DateTime.utc(2024, 1, 2, 3, 4, 5));
      expect(m.updatedAt, isNull);
    });

    test('avatarUrl wins over avatar', () {
      final m = ProfileModel().fromJson({'avatarUrl': 'a', 'avatar': 'b'});
      expect(m.avatarUrl, 'a');
    });

    test('parses flat json and empty json', () {
      expect(ProfileModel().fromJson({'id': 'x'}).id, 'x');
      final e = ProfileModel().fromJson({});
      expect(e.id, isNull);
      expect(e.statusCode, isNull);
    });

    test('wrong type throws', () {
      expect(
        () => ProfileModel().fromJson({'id': 5}),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => ProfileModel().fromJson({'createdAt': 'not-a-date'}),
        throwsFormatException,
      );
    });

    test('toJson round trip of fields', () {
      final m = ProfileModel().fromJson(json);
      final out = m.toJson();
      expect(out['id'], 'u1');
      expect(out['createdAt'], '2024-01-02T03:04:05.000Z');
      expect(out['updatedAt'], isNull);
    });

    test('displayLabel prefers displayName then username', () {
      expect(ProfileModel(displayName: 'D', username: 'u').displayLabel, 'D');
      expect(ProfileModel(displayName: '', username: 'u').displayLabel, 'u');
      expect(ProfileModel(username: 'u').displayLabel, 'u');
      expect(ProfileModel().displayLabel, isNull);
    });

    test('copyWith overrides and keeps', () {
      final m = ProfileModel(id: '1', username: 'a');
      final c = m.copyWith(username: 'b');
      expect(c.id, '1');
      expect(c.username, 'b');
    });
  });

  group('EditProfileRequestModel', () {
    test('toJson omits null/empty name and email but keeps empty website', () {
      final m = EditProfileRequestModel(
        firstName: '',
        lastName: 'L',
        email: null,
        website: '',
        information: '',
      );
      expect(m.toJson(), {'lastName': 'L', 'website': '', 'information': ''});
    });

    test('toJson includes all', () {
      final m = EditProfileRequestModel(
        firstName: 'F',
        lastName: 'L',
        email: 'e',
        website: 'w',
        information: 'i',
      );
      expect(m.toJson().length, 5);
    });

    test('fromJson', () {
      final m = EditProfileRequestModel().fromJson({'firstName': 'F'});
      expect(m.firstName, 'F');
      expect(m.email, isNull);
    });
  });

  group('CityLanguagesModel', () {
    test('parses wrapped', () {
      final m = CityLanguagesModel().fromJson({
        'success': true,
        'statusCode': 200,
        'data': {
          'defaultLanguage': 'de',
          'enabledLanguages': ['de', 'en', 5],
        },
      });
      expect(m.defaultLanguage, 'de');
      expect(m.enabledLanguages, ['de', 'en', '5']);
      expect(m.statusCode, '200');
    });

    test('missing keys default to empty', () {
      final m = CityLanguagesModel().fromJson({});
      expect(m.enabledLanguages, isEmpty);
      expect(m.defaultLanguage, isNull);
    });

    test('toJson', () {
      final m = CityLanguagesModel(
        defaultLanguage: 'de',
        enabledLanguages: ['de'],
      );
      expect((m.toJson()['data'] as Map)['enabledLanguages'], ['de']);
    });
  });

  group('LanguagePreferenceModel', () {
    test('parses wrapped and flat', () {
      final w = LanguagePreferenceModel().fromJson({
        'statusCode': '200',
        'data': {'id': '1', 'preferredLanguage': 'da'},
      });
      expect(w.preferredLanguage, 'da');
      expect(w.statusCode, '200');
      final f = LanguagePreferenceModel().fromJson({'preferredLanguage': 'en'});
      expect(f.preferredLanguage, 'en');
      expect(f.toJson()['data'], containsPair('preferredLanguage', 'en'));
    });
  });

  group('FAQModel', () {
    test('parses with action and without', () {
      final m = FAQModel().fromJson({
        'success': true,
        'statusCode': 200,
        'data': {
          'title': 'FAQ',
          'action': {'type': 'link', 'target': '/faq'},
        },
      });
      expect(m.title, 'FAQ');
      expect(m.action?.type, 'link');
      expect(FAQModel().fromJson({}).action, isNull);
    });

    test('toJson and copyWith', () {
      final m = FAQModel(title: 'a', message: 'm');
      expect((m.toJson()['data'] as Map)['title'], 'a');
      final c = m.copyWith(title: 'b');
      expect(c.title, 'b');
      expect(c.message, 'm');
    });
  });

  group('ProfilePageConfigModel', () {
    test('parses items', () {
      final m = ProfilePageConfigModel().fromJson({
        'success': true,
        'data': {
          'items': [
            {
              'id': '1',
              'slug': 'wishlist',
              'title': 'Wishlist',
              'icon': 'heart',
              'actionConfig': {'type': 'route', 'target': '/w'},
            },
            {'id': '2'},
          ],
        },
      });
      expect(m.items, hasLength(2));
      expect(m.items![0].slug, 'wishlist');
      expect(m.items![0].action?.target, '/w');
      expect(m.items![1].action, isNull);
    });

    test('missing data gives null items', () {
      expect(ProfilePageConfigModel().fromJson({}).items, isNull);
    });

    test('toJson', () {
      final item = ProfilePageItemModel(id: '1', title: 't');
      final out = ProfilePageConfigModel(items: [item]).toJson();
      expect(((out['data'] as Map)['items'] as List).first['id'], '1');
    });
  });

  group('NotificationPrefs', () {
    test('response parses data, int and string statusCode', () {
      final m = NotificationPrefsResponseModel().fromJson({
        'success': true,
        'statusCode': '200',
        'data': {
          'notificationsEnabled': true,
          'newsletterSubscription': {'id': 1},
          'wasteCalendarNotificationsEnabled': false,
        },
      });
      expect(m.statusCode, 200);
      expect(m.data!.notificationsEnabled, true);
      expect(m.data!.newsletterSubscribed, true);
      expect(m.data!.wasteCalendarNotificationsEnabled, false);
    });

    test('null newsletterSubscription means not subscribed', () {
      final d = NotificationPrefsData.fromJson({
        'newsletterSubscription': null,
      });
      expect(d.newsletterSubscribed, false);
      expect(d.notificationsEnabled, isNull);
    });

    test('non-map data and bad statusCode are tolerated', () {
      final m = NotificationPrefsResponseModel().fromJson({
        'data': 'oops',
        'statusCode': 'abc',
      });
      expect(m.data, isNull);
      expect(m.statusCode, isNull);
    });

    test('toJson', () {
      final d = NotificationPrefsData(
        notificationsEnabled: true,
        newsletterSubscribed: false,
      );
      expect(d.toJson()['newsletterSubscription'], isNull);
      expect(
        NotificationPrefsData(
          newsletterSubscribed: true,
        ).toJson()['newsletterSubscription'],
        true,
      );
      expect(
        NotificationPrefsResponseModel(data: d).toJson()['data'],
        isA<Map>(),
      );
    });
  });
}
