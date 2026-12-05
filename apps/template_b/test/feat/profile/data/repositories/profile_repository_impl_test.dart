import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/profile/data/models/city_languages_model.dart';
import 'package:template_b/feat/profile/data/models/edit_profile_request_model.dart';
import 'package:template_b/feat/profile/data/models/faq_model.dart';
import 'package:template_b/feat/profile/data/models/language_preference_model.dart';
import 'package:template_b/feat/profile/data/models/notification_prefs_model.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/data/models/profile_page_config_model.dart';
import 'package:template_b/feat/profile/data/repositories/profile_repository_impl.dart';
import 'package:template_b/feat/profile/domain/usecases/delete_account_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_city_languages_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_faq_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_language_preference_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_notification_prefs_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_profile_page_config_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_profile_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/save_notification_prefs_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/update_language_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/update_profile_usecase.dart';

import '../../../../helpers/profile_mocks.dart';

void main() {
  late MockProfileService service;
  late MockAuthService auth;
  late ProfileRepositoryImpl repo;
  final err = Exception('fail');

  setUpAll(() {
    registerFallbackValue(EditProfileRequestModel());
  });

  setUp(() {
    service = MockProfileService();
    auth = MockAuthService();
    repo = ProfileRepositoryImpl(service, auth);
  });

  test('getProfile delegates Right and Left', () async {
    final p = ProfileModel(id: '1');
    when(() => service.getProfile()).thenAnswer((_) async => Right(p));
    expect((await repo.getProfile()).toOption().toNullable(), p);
    when(() => service.getProfile()).thenAnswer((_) async => Left(err));
    expect((await repo.getProfile()).swap().toOption().toNullable(), err);
  });

  test('updateProfile sends request json', () async {
    when(
      () => service.updateProfile(any()),
    ).thenAnswer((_) async => Right(ProfileModel()));
    await repo.updateProfile(EditProfileRequestModel(firstName: 'A'));
    verify(() => service.updateProfile({'firstName': 'A'})).called(1);
  });

  test('deleteAccount clears tokens on success only', () async {
    when(
      () => service.deleteAccount(userId: any(named: 'userId')),
    ).thenAnswer((_) async => Right(ProfileModel()));
    when(() => auth.clearTokens()).thenAnswer((_) async {});
    final r = await repo.deleteAccount(userId: 'u');
    expect(r.isRight(), true);
    verify(() => auth.clearTokens()).called(1);

    clearInteractions(auth);
    when(
      () => service.deleteAccount(userId: any(named: 'userId')),
    ).thenAnswer((_) async => Left(err));
    final l = await repo.deleteAccount(userId: 'u');
    expect(l.isLeft(), true);
    verifyNever(() => auth.clearTokens());
  });

  test(
    'getFAQ and getProfilePageConfig and notification prefs delegate',
    () async {
      when(() => service.getFAQ()).thenAnswer((_) async => Right(FAQModel()));
      when(
        () => service.getProfilePageConfig(),
      ).thenAnswer((_) async => Left(err));
      when(
        () => service.getNotificationPrefs(),
      ).thenAnswer((_) async => Right(NotificationPrefsResponseModel()));
      when(
        () => service.saveNotificationPrefs(
          notificationsEnabled: any(named: 'notificationsEnabled'),
          newsletterSubscribed: any(named: 'newsletterSubscribed'),
          newsletterEmail: any(named: 'newsletterEmail'),
        ),
      ).thenAnswer((_) async => Right(NotificationPrefsResponseModel()));
      expect((await repo.getFAQ()).isRight(), true);
      expect((await repo.getProfilePageConfig()).isLeft(), true);
      expect((await repo.getNotificationPrefs()).isRight(), true);
      await repo.saveNotificationPrefs(notificationsEnabled: true);
      verify(
        () => service.saveNotificationPrefs(
          notificationsEnabled: true,
          newsletterSubscribed: null,
          newsletterEmail: null,
        ),
      ).called(1);
    },
  );

  group('status code gated calls', () {
    test('getCityLanguages Right only when statusCode == 200', () async {
      when(
        () => service.getCityLanguages(),
      ).thenAnswer((_) async => Right(CityLanguagesModel(statusCode: '200')));
      expect((await repo.getCityLanguages()).isRight(), true);

      when(() => service.getCityLanguages()).thenAnswer(
        (_) async =>
            Right(CityLanguagesModel(statusCode: '500', message: 'bad')),
      );
      final l = await repo.getCityLanguages();
      expect(l.swap().toOption().toNullable().toString(), contains('bad'));

      when(
        () => service.getCityLanguages(),
      ).thenAnswer((_) async => Right(CityLanguagesModel()));
      final d = await repo.getCityLanguages();
      expect(
        d.swap().toOption().toNullable().toString(),
        contains('Failed to load city languages'),
      );
    });

    test('getLanguagePreference gating', () async {
      when(() => service.getLanguagePreference()).thenAnswer(
        (_) async => Right(LanguagePreferenceModel(statusCode: '200')),
      );
      expect((await repo.getLanguagePreference()).isRight(), true);
      when(() => service.getLanguagePreference()).thenAnswer(
        (_) async => Right(LanguagePreferenceModel(statusCode: '404')),
      );
      expect((await repo.getLanguagePreference()).isLeft(), true);
      when(
        () => service.getLanguagePreference(),
      ).thenAnswer((_) async => Left(err));
      expect((await repo.getLanguagePreference()).isLeft(), true);
    });

    test('updateLanguage gating', () async {
      when(() => service.updateLanguage('de')).thenAnswer(
        (_) async => Right(LanguagePreferenceModel(statusCode: '200')),
      );
      expect((await repo.updateLanguage('de')).isRight(), true);
      when(() => service.updateLanguage('de')).thenAnswer(
        (_) async => Right(LanguagePreferenceModel(message: 'nope')),
      );
      final l = await repo.updateLanguage('de');
      expect(l.swap().toOption().toNullable().toString(), contains('nope'));
    });
  });

  group('use cases delegate to repository', () {
    late MockProfileRepository r;
    setUp(() => r = MockProfileRepository());

    test('get_* use cases', () async {
      when(() => r.getProfile()).thenAnswer((_) async => Right(ProfileModel()));
      when(() => r.getFAQ()).thenAnswer((_) async => Right(FAQModel()));
      when(
        () => r.getProfilePageConfig(),
      ).thenAnswer((_) async => Right(ProfilePageConfigModel()));
      when(
        () => r.getCityLanguages(),
      ).thenAnswer((_) async => Right(CityLanguagesModel()));
      when(
        () => r.getLanguagePreference(),
      ).thenAnswer((_) async => Right(LanguagePreferenceModel()));
      when(() => r.getNotificationPrefs()).thenAnswer((_) async => Left(err));
      const n = NoParams();
      expect((await GetProfileUseCase(repository: r).call(n)).isRight(), true);
      expect((await GetFAQUseCase(repository: r).call(n)).isRight(), true);
      expect(
        (await GetProfilePageConfigUseCase(repository: r).call(n)).isRight(),
        true,
      );
      expect(
        (await GetCityLanguagesUseCase(repository: r).call(n)).isRight(),
        true,
      );
      expect(
        (await GetLanguagePreferenceUseCase(repository: r).call(n)).isRight(),
        true,
      );
      expect(
        (await GetNotificationPrefsUseCase(repository: r).call(n)).isLeft(),
        true,
      );
    });

    test('param-taking use cases forward params', () async {
      when(
        () => r.updateLanguage(any()),
      ).thenAnswer((_) async => Right(LanguagePreferenceModel()));
      await UpdateLanguageUseCase(
        repository: r,
      ).call(const UpdateLanguageParams('fr'));
      verify(() => r.updateLanguage('fr')).called(1);

      final req = EditProfileRequestModel(firstName: 'x');
      when(
        () => r.updateProfile(any()),
      ).thenAnswer((_) async => Right(ProfileModel()));
      await UpdateProfileUseCase(
        repository: r,
      ).call(UpdateProfileParams(request: req));
      verify(() => r.updateProfile(req)).called(1);

      when(
        () => r.deleteAccount(userId: any(named: 'userId')),
      ).thenAnswer((_) async => const Right(null));
      await DeleteAccountUseCase(
        repository: r,
      ).call(const NoParams(), userId: 'u9');
      verify(() => r.deleteAccount(userId: 'u9')).called(1);

      when(
        () => r.saveNotificationPrefs(
          notificationsEnabled: any(named: 'notificationsEnabled'),
          newsletterSubscribed: any(named: 'newsletterSubscribed'),
          newsletterEmail: any(named: 'newsletterEmail'),
        ),
      ).thenAnswer((_) async => Right(NotificationPrefsResponseModel()));
      await SaveNotificationPrefsUseCase(repository: r).call(
        const SaveNotificationPrefsParams(
          newsletterSubscribed: true,
          newsletterEmail: 'e',
        ),
      );
      verify(
        () => r.saveNotificationPrefs(
          notificationsEnabled: null,
          newsletterSubscribed: true,
          newsletterEmail: 'e',
        ),
      ).called(1);
    });
  });
}
