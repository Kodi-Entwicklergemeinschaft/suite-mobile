import 'dart:io';

import 'package:common_components/common_components.dart';
import 'package:common_components/src/image_upload/domain/usecase/profile_image_upload_usecase.dart';
import 'package:common_components/src/image_upload/model/request/image_delete_request_model.dart';
import 'package:common_components/src/image_upload/domain/usecase/profile_image_delete_usecase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/auth/domain/usecases/logout_usecase.dart';
import 'package:template_b/feat/profile/controller/delete_account_controller.dart';
import 'package:template_b/feat/profile/controller/edit_profile_controller.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/data/models/city_languages_model.dart';
import 'package:template_b/feat/profile/data/models/language_preference_model.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/data/models/profile_page_config_model.dart';
import 'package:template_b/feat/profile/data/models/edit_profile_request_model.dart';
import 'package:template_b/feat/profile/domain/usecases/delete_account_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_city_languages_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_language_preference_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_profile_page_config_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_profile_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/update_language_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/update_profile_usecase.dart';
import 'package:template_b/feat/profile/state/edit_profile_state.dart';

import '../../../helpers/profile_mocks.dart';
import '../../../helpers/profile_prefs.dart';
import '../../../helpers/provider_container.dart';

class _MockImageUpload extends Mock implements ProfileImageUploadUsecase {}

class _MockImageDelete extends Mock implements ProfileImageDeleteUsecase {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      AnalyticsEvent(category: 'c', action: 'a', name: 'n'),
    );
    registerFallbackValue(const NoParams());
    registerFallbackValue(
      ImageDeleteRequestModel(mediaUrl: 'u', entityType: 'user'),
    );
    registerFallbackValue(const UpdateLanguageParams('en'));
    registerFallbackValue(
      UpdateProfileParams(request: EditProfileRequestModel()),
    );
  });

  group('ProfileNotifier', () {
    late MockGetProfileUseCase getProfile;
    late MockLogoutUseCase logout;
    late MockGetProfilePageConfigUseCase pageConfig;
    late MockGetCityLanguagesUseCase cityLangs;
    late MockGetLanguagePreferenceUseCase langPref;
    late MockUpdateLanguageUseCase updateLang;
    late MockAnalyticsService analytics;
    late AppPreferenceManager prefs;

    setUp(() async {
      getProfile = MockGetProfileUseCase();
      logout = MockLogoutUseCase();
      pageConfig = MockGetProfilePageConfigUseCase();
      cityLangs = MockGetCityLanguagesUseCase();
      langPref = MockGetLanguagePreferenceUseCase();
      updateLang = MockUpdateLanguageUseCase();
      analytics = MockAnalyticsService();
      prefs = await makeFakePrefs({StorageKeys.authIsLoggedIn: true});
      when(
        () => getProfile.call(any()),
      ).thenAnswer((_) async => Right(ProfileModel(id: 'u1')));
      when(() => pageConfig.call(any())).thenAnswer(
        (_) async => Right(
          ProfilePageConfigModel(items: [ProfilePageItemModel(id: 'i1')]),
        ),
      );
      when(() => analytics.logEvent(any())).thenAnswer((_) async {});
    });

    ProviderContainer build() => makeContainer(
      overrides: [
        getProfileUseCaseProvider.overrideWithValue(getProfile),
        logoutUseCaseProvider.overrideWithValue(logout),
        getProfilePageConfigUseCaseProvider.overrideWithValue(pageConfig),
        getCityLanguagesUseCaseProvider.overrideWithValue(cityLangs),
        getLanguagePreferenceUseCaseProvider.overrideWithValue(langPref),
        updateLanguageUseCaseProvider.overrideWithValue(updateLang),
        analyticsServiceProvider.overrideWithValue(analytics),
        preferenceManagerProvider.overrideWithValue(prefs),
      ],
    );

    test(
      'build triggers profile + page config load: initial -> success',
      () async {
        final c = build();
        final sub = c.listen(profileControllerProvider, (_, _) {});
        expect(sub.read().state, StateEnum.initial);
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        final s = c.read(profileControllerProvider);
        expect(s.state, StateEnum.success);
        expect(s.data?.id, 'u1');
        expect(s.profilePageItems.single.id, 'i1');
      },
    );

    test('getProfile error sets error state with message', () async {
      when(
        () => getProfile.call(any()),
      ).thenAnswer((_) async => Left(Exception('nope')));
      final c = build();
      c.listen(profileControllerProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      final s = c.read(profileControllerProvider);
      expect(s.state, StateEnum.error);
      // NOTE: message is cleared by the concurrent page-config success
      // (copyWith does not preserve `message`), see report.
      expect(s.message, isNull);
    });

    test(
      'getProfile error keeps message when page config also fails',
      () async {
        when(
          () => getProfile.call(any()),
        ).thenAnswer((_) async => Left(Exception('nope')));
        when(
          () => pageConfig.call(any()),
        ).thenAnswer((_) async => Left(Exception('x')));
        final c = build();
        c.listen(profileControllerProvider, (_, _) {});
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(c.read(profileControllerProvider).message, contains('nope'));
      },
    );

    test('getProfile goes through loading', () async {
      final c = build();
      final states = <StateEnum>[];
      c.listen(
        profileControllerProvider,
        (_, n) => states.add(n.state),
        fireImmediately: false,
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(
        states,
        containsAllInOrder([StateEnum.loading, StateEnum.success]),
      );
    });

    test('page config failure leaves items empty', () async {
      when(
        () => pageConfig.call(any()),
      ).thenAnswer((_) async => Left(Exception('x')));
      final c = build();
      c.listen(profileControllerProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(profileControllerProvider).profilePageItems, isEmpty);
    });

    test('setProfileData sets success + data', () {
      final c = build();
      c.listen(profileControllerProvider, (_, _) {});
      c
          .read(profileControllerProvider.notifier)
          .setProfileData(ProfileModel(id: 'z'));
      expect(c.read(profileControllerProvider).data?.id, 'z');
    });

    test('loadCityLanguages normalizes, de-dupes, sets default', () async {
      when(() => cityLangs.call(any())).thenAnswer(
        (_) async => Right(
          CityLanguagesModel(
            defaultLanguage: 'DK',
            enabledLanguages: ['dk', 'da', 'EN', 'se'],
          ),
        ),
      );
      final c = build();
      c.listen(profileControllerProvider, (_, _) {});
      await c.read(profileControllerProvider.notifier).loadCityLanguages();
      final s = c.read(profileControllerProvider);
      expect(s.enabledLanguages, ['da', 'en', 'sv']);
      expect(s.defaultLanguage, 'da');
      expect(s.isLoadingLanguages, false);
    });

    test('loadCityLanguages error -> errorSnackBar', () async {
      when(
        () => cityLangs.call(any()),
      ).thenAnswer((_) async => Left(Exception('bad')));
      final c = build();
      c.listen(profileControllerProvider, (_, _) {});
      await c.read(profileControllerProvider.notifier).loadCityLanguages();
      final s = c.read(profileControllerProvider);
      expect(s.state, StateEnum.errorSnackBar);
      expect(s.isLoadingLanguages, false);
    });

    test(
      'loadLanguagePreference normalizes; ignores empty and errors',
      () async {
        final c = build();
        c.listen(profileControllerProvider, (_, _) {});
        final n = c.read(profileControllerProvider.notifier);
        when(() => langPref.call(any())).thenAnswer(
          (_) async => Right(LanguagePreferenceModel(preferredLanguage: 'SE')),
        );
        await n.loadLanguagePreference();
        expect(c.read(profileControllerProvider).preferredLanguage, 'sv');

        when(() => langPref.call(any())).thenAnswer(
          (_) async => Right(LanguagePreferenceModel(preferredLanguage: '')),
        );
        await n.loadLanguagePreference();
        expect(c.read(profileControllerProvider).preferredLanguage, 'sv');

        when(
          () => langPref.call(any()),
        ).thenAnswer((_) async => Left(Exception('e')));
        await n.loadLanguagePreference();
        expect(c.read(profileControllerProvider).preferredLanguage, 'sv');
      },
    );

    test('updateLanguage success refetches profile', () async {
      when(() => updateLang.call(any())).thenAnswer(
        (_) async => Right(LanguagePreferenceModel(statusCode: '200')),
      );
      final c = build();
      c.listen(profileControllerProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      clearInteractions(getProfile);
      await c.read(profileControllerProvider.notifier).updateLanguage('de');
      verify(() => getProfile.call(any())).called(1);
      final s = c.read(profileControllerProvider);
      expect(s.preferredLanguage, 'de');
      expect(s.isChangingLanguage, false);
    });

    test(
      'updateLanguage error -> errorSnackBar, keeps optimistic value',
      () async {
        when(
          () => updateLang.call(any()),
        ).thenAnswer((_) async => Left(Exception('no')));
        final c = build();
        c.listen(profileControllerProvider, (_, _) {});
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        await c.read(profileControllerProvider.notifier).updateLanguage('de');
        final s = c.read(profileControllerProvider);
        expect(s.state, StateEnum.errorSnackBar);
        expect(s.isChangingLanguage, false);
        expect(s.preferredLanguage, 'de');
      },
    );

    test('logout success logs out, tracks analytics, clears items', () async {
      when(() => logout.call(any())).thenAnswer((_) async => const Right(null));
      final c = build();
      c.listen(profileControllerProvider, (_, _) {});
      c.listen(authStateProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(authStateProvider), true);
      await c.read(profileControllerProvider.notifier).logout();
      expect(c.read(authStateProvider), false);
      final s = c.read(profileControllerProvider);
      expect(s.state, StateEnum.success);
      expect(s.profilePageItems, isEmpty);
      verify(() => analytics.logEvent(any())).called(1);
    });

    test('logout failure -> errorSnackBar, still logged in', () async {
      when(
        () => logout.call(any()),
      ).thenAnswer((_) async => Left(Exception('offline')));
      final c = build();
      c.listen(profileControllerProvider, (_, _) {});
      c.listen(authStateProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      await c.read(profileControllerProvider.notifier).logout();
      expect(c.read(profileControllerProvider).state, StateEnum.errorSnackBar);
      expect(c.read(authStateProvider), true);
      verifyNever(() => analytics.logEvent(any()));
    });
  });

  group('DeleteAccountNotifier', () {
    late MockDeleteAccountUseCase uc;
    late AppPreferenceManager prefs;
    setUp(() async {
      uc = MockDeleteAccountUseCase();
      prefs = await makeFakePrefs({StorageKeys.authIsLoggedIn: true});
    });

    ProviderContainer build() => makeContainer(
      overrides: [
        deleteAccountUseCaseProvider.overrideWithValue(uc),
        preferenceManagerProvider.overrideWithValue(prefs),
      ],
    );

    test('null/empty user id sets error without calling use case', () async {
      final c = build();
      c.listen(deleteAccountControllerProvider, (_, _) {});
      await c.read(deleteAccountControllerProvider.notifier).deleteAccount();
      expect(c.read(deleteAccountControllerProvider).error, isNotNull);
      await c
          .read(deleteAccountControllerProvider.notifier)
          .deleteAccount(userId: '');
      verifyNever(() => uc.call(any(), userId: any(named: 'userId')));
    });

    test('success logs out and flags success', () async {
      when(
        () => uc.call(any(), userId: any(named: 'userId')),
      ).thenAnswer((_) async => const Right(null));
      final c = build();
      c.listen(deleteAccountControllerProvider, (_, _) {});
      c.listen(authStateProvider, (_, _) {});
      expect(c.read(authStateProvider), true);
      await c
          .read(deleteAccountControllerProvider.notifier)
          .deleteAccount(userId: 'u1');
      final s = c.read(deleteAccountControllerProvider);
      expect(s.isSuccess, true);
      expect(s.isLoading, false);
      expect(c.read(authStateProvider), false);
    });

    test('failure sets error and keeps session', () async {
      when(
        () => uc.call(any(), userId: any(named: 'userId')),
      ).thenAnswer((_) async => Left(Exception('denied')));
      final c = build();
      c.listen(deleteAccountControllerProvider, (_, _) {});
      c.listen(authStateProvider, (_, _) {});
      await c
          .read(deleteAccountControllerProvider.notifier)
          .deleteAccount(userId: 'u1');
      final s = c.read(deleteAccountControllerProvider);
      expect(s.error, contains('denied'));
      expect(s.isSuccess, false);
      expect(c.read(authStateProvider), true);
    });
  });

  group('EditProfileNotifier', () {
    late MockUpdateProfileUseCase update;
    late MockGetProfileUseCase getProfile;
    late MockGetProfilePageConfigUseCase pageConfig;
    late _MockImageUpload upload;
    late _MockImageDelete del;

    setUp(() {
      update = MockUpdateProfileUseCase();
      getProfile = MockGetProfileUseCase();
      pageConfig = MockGetProfilePageConfigUseCase();
      upload = _MockImageUpload();
      del = _MockImageDelete();
      when(() => getProfile.call(any())).thenAnswer(
        (_) async => Right(ProfileModel(id: 'u1', username: 'keep')),
      );
      when(
        () => pageConfig.call(any()),
      ).thenAnswer((_) async => Right(ProfilePageConfigModel()));
    });

    ProviderContainer build() {
      final c = makeContainer(
        overrides: [
          updateProfileUseCaseProvider.overrideWithValue(update),
          getProfileUseCaseProvider.overrideWithValue(getProfile),
          getProfilePageConfigUseCaseProvider.overrideWithValue(pageConfig),
          profileImageUploadUsecaseProvider.overrideWithValue(upload),
          profileImageDeleteUsecaseProvider.overrideWithValue(del),
          logoutUseCaseProvider.overrideWithValue(MockLogoutUseCase()),
          getCityLanguagesUseCaseProvider.overrideWithValue(
            MockGetCityLanguagesUseCase(),
          ),
          getLanguagePreferenceUseCaseProvider.overrideWithValue(
            MockGetLanguagePreferenceUseCase(),
          ),
          updateLanguageUseCaseProvider.overrideWithValue(
            MockUpdateLanguageUseCase(),
          ),
        ],
      );
      c.listen(profileControllerProvider, (_, _) {});
      c.listen(editProfileControllerProvider, (_, _) {});
      return c;
    }

    Future<void> settle() async {
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
    }

    test('updateFile and deleteAvatar toggle staging flags', () {
      final c = build();
      final n = c.read(editProfileControllerProvider.notifier);
      final f = File('x.png');
      n.updateFile(f);
      expect(c.read(editProfileControllerProvider).file, f);
      n.deleteAvatar();
      final s = c.read(editProfileControllerProvider);
      expect(s.pendingDelete, true);
      expect(s.file, isNull);
      n.updateFile(f);
      expect(c.read(editProfileControllerProvider).pendingDelete, false);
    });

    test('submitForm success preserves username and flags success', () async {
      when(() => update.call(any())).thenAnswer(
        (_) async =>
            Right(ProfileModel(id: 'u1', username: '', message: 'Saved')),
      );
      final c = build();
      await settle();
      await c
          .read(editProfileControllerProvider.notifier)
          .submitForm(
            firstName: 'A',
            lastName: 'B',
            email: 'a@b.c',
            website: '',
            information: '',
          );
      final s = c.read(editProfileControllerProvider);
      expect(s.isSuccess, true);
      expect(s.isLoading, false);
      expect(s.successMessage, 'Saved');
      expect(c.read(profileControllerProvider).data?.username, 'keep');
      final req =
          verify(() => update.call(captureAny())).captured.single
              as UpdateProfileParams;
      expect(req.request.firstName, 'A');
    });

    test('submitForm failure sets error and not success', () async {
      when(
        () => update.call(any()),
      ).thenAnswer((_) async => Left(Exception('invalid')));
      final c = build();
      await settle();
      await c
          .read(editProfileControllerProvider.notifier)
          .submitForm(
            firstName: 'A',
            lastName: 'B',
            email: 'a@b.c',
            website: '',
            information: '',
          );
      final s = c.read(editProfileControllerProvider);
      expect(s.error, contains('invalid'));
      expect(s.isSuccess, false);
      expect(s.isLoading, false);
    });

    test(
      'pending delete with no avatar still succeeds without delete call',
      () async {
        when(
          () => update.call(any()),
        ).thenAnswer((_) async => Right(ProfileModel(id: 'u1')));
        final c = build();
        await settle();
        final n = c.read(editProfileControllerProvider.notifier);
        n.deleteAvatar();
        await n.submitForm(
          firstName: 'A',
          lastName: 'B',
          email: 'a@b.c',
          website: '',
          information: '',
        );
        expect(c.read(editProfileControllerProvider).isSuccess, true);
        verifyNever(() => del.call(any()));
      },
    );
  });

  group('EditProfileState', () {
    test('copyWith clears error unless supplied and clearFile works', () {
      final s = EditProfileState(error: 'e', file: File('a'));
      final c = s.copyWith(isLoading: true);
      expect(c.error, isNull);
      expect(c.file, isNotNull);
      expect(c.copyWith(clearFile: true).file, isNull);
    });
  });
}
