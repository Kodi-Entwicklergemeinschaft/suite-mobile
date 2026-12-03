import 'dart:convert';

import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_c/core/constant/api_endpoints.dart';
import 'package:template_c/feat/profile/data/models/city_languages_model.dart';
import 'package:template_c/feat/profile/data/models/faq_model.dart';
import 'package:template_c/feat/profile/data/models/language_preference_model.dart';
import 'package:template_c/feat/profile/data/models/profile_model.dart';
import 'package:template_c/feat/profile/data/models/notification_prefs_model.dart';
import 'package:template_c/feat/profile/data/models/profile_page_config_model.dart';
import 'package:template_c/core/utils/config_mode.dart';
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
    if (!isLiveMode) {
      final jsonStr = await rootBundle.loadString('assets/config/profile.json');
      final data = json.decode(jsonStr) as Map<String, dynamic>;
      return Right(ProfileModel().fromJson(data));
    }
    return await _apiHelper.getRequest<ProfileModel>(
      path: ApiEndpoints.profileGet,
      create: () => ProfileModel(),
    );
  }

  /// Update user profile.
  Future<Either<Exception, ProfileModel>> updateProfile(
    Map<String, dynamic> data, {
    required String userId,
  }) async {
    if (!isLiveMode) return Right(ProfileModel());
    final path = '${ApiEndpoints.profileBase}/$userId';
    return await _apiHelper.putRequest<ProfileModel>(
      path: path,
      body: data,
      create: () => ProfileModel(),
    );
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

  // /// Fetch FAQ from API
  Future<Either<Exception, FAQModel>> getFAQ() async {
    if (!isLiveMode) {
      final jsonStr = await rootBundle.loadString('assets/config/faq.json');
      final data = json.decode(jsonStr) as Map<String, dynamic>;
      return Right(FAQModel().fromJson(data));
    }
    return await _apiHelper.getRequest<FAQModel>(
      path: ApiEndpoints.faqConfig,
      create: () => FAQModel(),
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

  /// Fetch languages enabled for the user's city
  Future<Either<Exception, CityLanguagesModel>> getCityLanguages() async {
    if (!isLiveMode) {
      // Offline/demo mode ships English and German only.
      return Right(
        CityLanguagesModel(
          success: true,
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
    if (!isLiveMode) return Right(LanguagePreferenceModel());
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
        LanguagePreferenceModel(preferredLanguage: language, success: true),
      );
    }
    return await _apiHelper.patchRequest<LanguagePreferenceModel>(
      path: ApiEndpoints.mePreferences,
      body: {'preferredLanguage': language},
      create: () => LanguagePreferenceModel(),
    );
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
}
