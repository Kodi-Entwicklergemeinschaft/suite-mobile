import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/feat/profile/data/models/city_languages_model.dart';
import 'package:template_b/feat/profile/data/models/faq_model.dart';
import 'package:template_b/feat/profile/data/models/language_preference_model.dart';
import 'package:template_b/feat/profile/data/models/notification_prefs_model.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/data/models/profile_page_config_model.dart';
import 'package:template_b/feat/profile/service/profile_service.dart';

import '../../../helpers/mocks.dart';

void main() {
  late MockApiHelper api;
  late ProfileService service;

  setUp(() {
    api = MockApiHelper();
    service = ProfileService(apiHelper: api);
  });

  final err = Exception('boom');

  test('getProfile hits profileGet and returns Right', () async {
    final model = ProfileModel(id: '1');
    when(
      () => api.getRequest<ProfileModel>(
        path: any(named: 'path'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(model));

    final r = await service.getProfile();
    expect(r.getOrElse(() => throw 'x'), model);
    verify(
      () => api.getRequest<ProfileModel>(
        path: ApiEndpoints.profileGet,
        create: any(named: 'create'),
      ),
    ).called(1);
  });

  test('getProfile propagates Left', () async {
    when(
      () => api.getRequest<ProfileModel>(
        path: any(named: 'path'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Left(err));
    final r = await service.getProfile();
    expect(r.isLeft(), true);
  });

  test('updateProfile sends PUT with body', () async {
    when(
      () => api.putRequest<ProfileModel>(
        path: any(named: 'path'),
        body: any(named: 'body'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(ProfileModel()));
    await service.updateProfile({'firstName': 'A'});
    verify(
      () => api.putRequest<ProfileModel>(
        path: ApiEndpoints.profileUpdate,
        body: {'firstName': 'A'},
        create: any(named: 'create'),
      ),
    ).called(1);
  });

  test('deleteAccount builds path with user id', () async {
    when(
      () => api.deleteRequest<ProfileModel>(
        path: any(named: 'path'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(ProfileModel()));
    await service.deleteAccount(userId: 'abc');
    verify(
      () => api.deleteRequest<ProfileModel>(
        path: '${ApiEndpoints.profileBase}/abc',
        create: any(named: 'create'),
      ),
    ).called(1);
  });

  // getFAQ reads the bundled assets/config/faq.json in this build (see
  // test/offline/offline_mode_test.dart), so only the API-backed calls are
  // checked here.
  test('getProfilePageConfig / getCityLanguages paths', () async {
    when(
      () => api.getRequest<ProfilePageConfigModel>(
        path: any(named: 'path'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(ProfilePageConfigModel()));
    when(
      () => api.getRequest<CityLanguagesModel>(
        path: any(named: 'path'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(CityLanguagesModel()));
    await service.getProfilePageConfig();
    await service.getCityLanguages();
    verify(
      () => api.getRequest<ProfilePageConfigModel>(
        path: ApiEndpoints.profilePageConfig,
        create: any(named: 'create'),
      ),
    ).called(1);
    verify(
      () => api.getRequest<CityLanguagesModel>(
        path: ApiEndpoints.cityLanguages,
        create: any(named: 'create'),
      ),
    ).called(1);
  });

  test('getLanguagePreference uses mePreferences', () async {
    when(
      () => api.getRequest<LanguagePreferenceModel>(
        path: any(named: 'path'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(LanguagePreferenceModel()));
    await service.getLanguagePreference();
    verify(
      () => api.getRequest<LanguagePreferenceModel>(
        path: ApiEndpoints.mePreferences,
        create: any(named: 'create'),
      ),
    ).called(1);
  });

  test('updateLanguage patches backend language code (da -> dk)', () async {
    when(
      () => api.patchRequest<LanguagePreferenceModel>(
        path: any(named: 'path'),
        body: any(named: 'body'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(LanguagePreferenceModel()));
    await service.updateLanguage('da');
    verify(
      () => api.patchRequest<LanguagePreferenceModel>(
        path: ApiEndpoints.mePreferences,
        body: {'preferredLanguage': 'dk'},
        create: any(named: 'create'),
      ),
    ).called(1);
  });

  test('getNotificationPrefs uses mePreferences', () async {
    when(
      () => api.getRequest<NotificationPrefsResponseModel>(
        path: any(named: 'path'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(NotificationPrefsResponseModel()));
    final r = await service.getNotificationPrefs();
    expect(r.isRight(), true);
  });

  test('saveNotificationPrefs only sends provided fields', () async {
    when(
      () => api.patchRequest<NotificationPrefsResponseModel>(
        path: any(named: 'path'),
        body: any(named: 'body'),
        create: any(named: 'create'),
      ),
    ).thenAnswer((_) async => Right(NotificationPrefsResponseModel()));
    await service.saveNotificationPrefs(notificationsEnabled: false);
    verify(
      () => api.patchRequest<NotificationPrefsResponseModel>(
        path: ApiEndpoints.mePreferences,
        body: {'notificationsEnabled': false},
        create: any(named: 'create'),
      ),
    ).called(1);

    await service.saveNotificationPrefs(
      newsletterSubscribed: true,
      newsletterEmail: 'a@b.c',
    );
    verify(
      () => api.patchRequest<NotificationPrefsResponseModel>(
        path: ApiEndpoints.mePreferences,
        body: {'newsletterSubscribed': true, 'newsletterEmail': 'a@b.c'},
        create: any(named: 'create'),
      ),
    ).called(1);
  });
}
