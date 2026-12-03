import 'package:network/network.dart';
import 'package:template_c/feat/profile/data/models/city_languages_model.dart';
import 'package:template_c/feat/profile/data/models/edit_profile_request_model.dart';
import 'package:template_c/feat/profile/data/models/faq_model.dart';
import 'package:template_c/feat/profile/data/models/language_preference_model.dart';
import 'package:template_c/feat/profile/data/models/profile_model.dart';
import 'package:template_c/feat/profile/data/models/notification_prefs_model.dart';
import 'package:template_c/feat/profile/data/models/profile_page_config_model.dart';

/// Abstract repository for profile operations
abstract class ProfileRepository {
  /// Fetch current user profile
  Future<Either<Exception, ProfileModel>> getProfile();

  /// Update user profile
  Future<Either<Exception, ProfileModel>> updateProfile(
    EditProfileRequestModel request, {
    required String userId,
  });

  /// Delete user account
  Future<Either<Exception, void>> deleteAccount({String? userId});

  /// Fetch FAQ
  Future<Either<Exception, FAQModel>> getFAQ();

  /// Fetch the current user's notification/newsletter preferences
  Future<Either<Exception, NotificationPrefsResponseModel>>
  getNotificationPrefs();

  /// Save the current user's notification/newsletter preferences
  Future<Either<Exception, NotificationPrefsResponseModel>>
  saveNotificationPrefs({
    bool? notificationsEnabled,
    bool? newsletterSubscribed,
    String? newsletterEmail,
  });

  /// Fetch languages enabled for the user's city
  Future<Either<Exception, CityLanguagesModel>> getCityLanguages();

  /// Fetch the user's persisted language preference
  Future<Either<Exception, LanguagePreferenceModel>> getLanguagePreference();

  /// Persist the user's language preference
  Future<Either<Exception, LanguagePreferenceModel>> updateLanguage(
    String language,
  );

  /// Fetch config-driven action items shown below Settings on the profile page
  Future<Either<Exception, ProfilePageConfigModel>> getProfilePageConfig();
}
