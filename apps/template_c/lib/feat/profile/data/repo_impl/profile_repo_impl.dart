import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_c/feat/auth/serivces/auth_service.dart';
import 'package:template_c/feat/profile/data/models/city_languages_model.dart';
import 'package:template_c/feat/profile/data/models/edit_profile_request_model.dart';
import 'package:template_c/feat/profile/data/models/faq_model.dart';
import 'package:template_c/feat/profile/data/models/language_preference_model.dart';
import 'package:template_c/feat/profile/data/models/profile_model.dart';
import 'package:template_c/feat/profile/data/models/notification_prefs_model.dart';
import 'package:template_c/feat/profile/data/models/profile_page_config_model.dart';
import 'package:template_c/feat/profile/domain/repositories/profile_repository.dart';
import 'package:template_c/feat/profile/services/profile_service.dart';

/// Implementation of ProfileRepository
/// Responsibility: Business logic, validation, data transformation
/// Calls ProfileService for API calls
class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileService _profileService;
  final AuthService _authService;

  ProfileRepositoryImpl(this._profileService, this._authService);

  @override
  Future<Either<Exception, ProfileModel>> getProfile() async {
    final result = await _profileService.getProfile();
    return result.fold(
      (error) => Left(error),
      (profileModel) => Right(profileModel),
    );
  }

  @override
  Future<Either<Exception, ProfileModel>> updateProfile(
    EditProfileRequestModel request, {
    required String userId,
  }) async {
    final result = await _profileService.updateProfile(
      request.toJson(),
      userId: userId,
    );
    return result.fold(
      (error) => Left(error),
      (profileModel) => Right(profileModel),
    );
  }

  @override
  Future<Either<Exception, void>> deleteAccount({String? userId}) async {
    final result = await _profileService.deleteAccount(userId: userId);
    return result.fold((error) => Left(error), (_) async {
      await _authService.clearTokens();
      return const Right(null);
    });
  }

  @override
  Future<Either<Exception, FAQModel>> getFAQ() async {
    final result = await _profileService.getFAQ();
    return result.fold((error) => Left(error), (faq) => Right(faq));
  }

  @override
  Future<Either<Exception, NotificationPrefsResponseModel>>
  getNotificationPrefs() async {
    final result = await _profileService.getNotificationPrefs();
    return result.fold((error) => Left(error), (response) => Right(response));
  }

  @override
  Future<Either<Exception, NotificationPrefsResponseModel>>
  saveNotificationPrefs({
    bool? notificationsEnabled,
    bool? newsletterSubscribed,
    String? newsletterEmail,
  }) async {
    final result = await _profileService.saveNotificationPrefs(
      notificationsEnabled: notificationsEnabled,
      newsletterSubscribed: newsletterSubscribed,
      newsletterEmail: newsletterEmail,
    );
    return result.fold((error) => Left(error), (response) => Right(response));
  }

  @override
  Future<Either<Exception, CityLanguagesModel>> getCityLanguages() async {
    final result = await _profileService.getCityLanguages();
    return result.fold((error) => Left(error), (cityLanguages) {
      if (cityLanguages.statusCode == '200') return Right(cityLanguages);
      return Left(
        Exception(cityLanguages.message ?? 'Failed to load city languages'),
      );
    });
  }

  @override
  Future<Either<Exception, LanguagePreferenceModel>>
  getLanguagePreference() async {
    final result = await _profileService.getLanguagePreference();
    return result.fold((error) => Left(error), (preference) {
      if (preference.statusCode == '200') return Right(preference);
      return Left(
        Exception(preference.message ?? 'Failed to load language preference'),
      );
    });
  }

  @override
  Future<Either<Exception, LanguagePreferenceModel>> updateLanguage(
    String language,
  ) async {
    final result = await _profileService.updateLanguage(language);
    return result.fold((error) => Left(error), (preference) {
      if (preference.statusCode == '200') return Right(preference);
      return Left(Exception(preference.message ?? 'Failed to update language'));
    });
  }

  @override
  Future<Either<Exception, ProfilePageConfigModel>>
  getProfilePageConfig() async {
    final result = await _profileService.getProfilePageConfig();
    return result.fold((error) => Left(error), (config) => Right(config));
  }
}

/// Riverpod provider for ProfileRepository
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final profileService = ref.watch(profileServiceProvider);
  final authService = ref.watch(authServiceProvider);
  return ProfileRepositoryImpl(profileService, authService);
});
