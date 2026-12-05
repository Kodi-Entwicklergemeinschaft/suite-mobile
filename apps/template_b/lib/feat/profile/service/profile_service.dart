import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/core/utils/language_code_utils.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/data/models/faq_model.dart';
import 'package:template_b/feat/profile/data/models/profile_page_config_model.dart';
import 'package:template_b/feat/profile/data/models/city_languages_model.dart';
import 'package:template_b/feat/profile/data/models/language_preference_model.dart';
import 'package:template_b/feat/profile/data/models/notification_prefs_model.dart';
import 'package:template_b/core/utils/config_mode.dart';
import 'package:template_b/core/utils/offline_demo_store.dart';
import 'dart:convert';
import 'package:flutter/services.dart';

/// Provider for ProfileService
final profileServiceProvider = Provider<ProfileService>((ref) {
  final apiHelper = ref.watch(apiHelperProvider);
  return ProfileService(apiHelper: apiHelper);
});

/// Service for handling profile-related API calls
class ProfileService {
  final ApiHelper _apiHelper;

  ProfileService({required ApiHelper apiHelper}) : _apiHelper = apiHelper;

  /// Fetch user profile from API
  Future<Either<Exception, ProfileModel>> getProfile() async {
    if (!isLiveMode) return _getDemoProfile();
    return await _apiHelper.getRequest<ProfileModel>(
      path: ApiEndpoints.profileGet,
      create: () => ProfileModel(),
    );
  }

  /// Update current user profile.
  Future<Either<Exception, ProfileModel>> updateProfile(
    Map<String, dynamic> data,
  ) async {
    if (!isLiveMode) {
      // Keep the edits for this session and answer with the updated profile.
      OfflineDemoStore.profileChanges.addAll(data);
      return _getDemoProfile(message: 'Profil erfolgreich aktualisiert');
    }
    return await _apiHelper.putRequest<ProfileModel>(
      path: ApiEndpoints.profileUpdate,
      body: data,
      create: () => ProfileModel(),
    );
  }

  /// The bundled demo profile with the session's edits applied.
  Future<Either<Exception, ProfileModel>> _getDemoProfile({
    String? message,
  }) async {
    try {
      final jsonStr = await rootBundle.loadString('assets/config/profile.json');
      final root = json.decode(jsonStr) as Map<String, dynamic>;
      final profile = {
        ...root['data'] as Map<String, dynamic>,
        ...OfflineDemoStore.profileChanges,
      };
      final fullName =
          '${profile['firstName'] ?? ''} ${profile['lastName'] ?? ''}'.trim();
      if (fullName.isNotEmpty) profile['displayName'] = fullName;
      return Right(
        ProfileModel().fromJson({
          ...root,
          'data': profile,
          if (message != null) 'message': message,
        }),
      );
    } catch (e) {
      return Left(Exception('Failed to load demo profile: $e'));
    }
  }

  /// Delete user account
  Future<Either<Exception, ProfileModel>> deleteAccount({
    String? userId,
  }) async {
    if (!isLiveMode) return Right(ProfileModel());
    final path = '${ApiEndpoints.profileBase}/$userId';
    return await _apiHelper.deleteRequest<ProfileModel>(
      path: path,
      create: () => ProfileModel(),
    );
  }

  /// Fetch FAQ from API
  Future<Either<Exception, FAQModel>> getFAQ() async {
    // The FAQ always comes from the bundled config (also in live mode).
    try {
      final jsonStr = await rootBundle.loadString('assets/config/faq.json');
      final data = json.decode(jsonStr) as Map<String, dynamic>;
      return Right(FAQModel().fromJson(data));
    } catch (e) {
      return Left(Exception('Failed to load FAQ: $e'));
    }
  }

  /// Fetch config-driven action items shown below Settings on the profile page
  Future<Either<Exception, ProfilePageConfigModel>>
  getProfilePageConfig() async {
    if (!isLiveMode) {
      // Offline/demo mode: no extra config-driven profile rows.
      return Right(ProfilePageConfigModel(success: true, items: const []));
    }
    return await _apiHelper.getRequest<ProfilePageConfigModel>(
      path: ApiEndpoints.profilePageConfig,
      create: () => ProfilePageConfigModel(),
    );
  }

  /// Fetch languages enabled for the user's city
  Future<Either<Exception, CityLanguagesModel>> getCityLanguages() async {
    if (!isLiveMode) {
      // Offline/demo mode ships English and German only.
      return Right(
        CityLanguagesModel(
          success: true,
          statusCode: '200',
          defaultLanguage: 'de',
          enabledLanguages: const ['de', 'en'],
        ),
      );
    }
    return await _apiHelper.getRequest<CityLanguagesModel>(
      path: ApiEndpoints.cityLanguages,
      create: () => CityLanguagesModel(),
    );
  }

  /// Fetch the user's persisted language preference
  Future<Either<Exception, LanguagePreferenceModel>>
  getLanguagePreference() async {
    if (!isLiveMode) {
      // The repository only accepts a 200 response; no saved preference.
      return Right(LanguagePreferenceModel(success: true, statusCode: '200'));
    }
    return await _apiHelper.getRequest<LanguagePreferenceModel>(
      path: ApiEndpoints.mePreferences,
      create: () => LanguagePreferenceModel(),
    );
  }

  /// Persist the user's language preference
  Future<Either<Exception, LanguagePreferenceModel>> updateLanguage(
    String language,
  ) async {
    if (!isLiveMode) {
      return Right(
        LanguagePreferenceModel(
          preferredLanguage: language,
          success: true,
          statusCode: '200',
        ),
      );
    }
    return await _apiHelper.patchRequest<LanguagePreferenceModel>(
      path: ApiEndpoints.mePreferences,
      body: {'preferredLanguage': toBackendLanguageCode(language)},
      create: () => LanguagePreferenceModel(),
    );
  }

  /// Fetch the current user's notification/newsletter preferences
  Future<Either<Exception, NotificationPrefsResponseModel>>
  getNotificationPrefs() async {
    if (!isLiveMode) {
      return Right(
        NotificationPrefsResponseModel(
          success: true,
          data: NotificationPrefsData(
            notificationsEnabled: false,
            newsletterSubscribed: false,
            wasteCalendarNotificationsEnabled: false,
          ),
        ),
      );
    }
    return await _apiHelper.getRequest<NotificationPrefsResponseModel>(
      path: ApiEndpoints.mePreferences,
      create: () => NotificationPrefsResponseModel(),
    );
  }

  /// Save the current user's notification/newsletter preferences. Only the
  /// fields the caller actually asked to change are sent — see
  /// SaveNotificationPrefsUseCase's params doc for why.
  Future<Either<Exception, NotificationPrefsResponseModel>>
  saveNotificationPrefs({
    bool? notificationsEnabled,
    bool? newsletterSubscribed,
    String? newsletterEmail,
  }) async {
    if (!isLiveMode) {
      // Offline/demo mode: nothing is stored server-side; echo the change.
      return Right(
        NotificationPrefsResponseModel(
          success: true,
          data: NotificationPrefsData(
            notificationsEnabled: notificationsEnabled ?? false,
            newsletterSubscribed: newsletterSubscribed ?? false,
            wasteCalendarNotificationsEnabled: false,
          ),
        ),
      );
    }
    return await _apiHelper.patchRequest<NotificationPrefsResponseModel>(
      path: ApiEndpoints.mePreferences,
      body: {
        if (notificationsEnabled != null)
          'notificationsEnabled': notificationsEnabled,
        if (newsletterSubscribed != null)
          'newsletterSubscribed': newsletterSubscribed,
        if (newsletterEmail != null) 'newsletterEmail': newsletterEmail,
      },
      create: () => NotificationPrefsResponseModel(),
    );
  }
}
