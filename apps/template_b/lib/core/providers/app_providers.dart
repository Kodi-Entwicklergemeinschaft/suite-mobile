import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:onboarding/onboarding.dart';
import 'package:network/network.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/analytics_config/presentation/analytics_config_provider.dart';
import 'package:template_b/analytics_config/presentation/analytics_consent_provider.dart';
import 'package:template_b/core/constants/analytics_constants.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/core/constants/common_enums.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/core/utils/config_mode.dart';
import 'package:template_b/core/utils/offline_api_blocker.dart';
import 'package:template_b/core/utils/session_expire_dialog.dart';
import 'package:common_components/common_components.dart';
import 'package:common_components/src/image_upload/data/service/image_upload_service.dart';
import 'package:common_components/src/image_upload/model/request/image_delete_request_model.dart';
import 'package:common_components/src/image_upload/model/request/image_upload_request_model.dart';
import 'package:common_components/src/image_upload/model/response/image_upload_response_model.dart';
import 'package:template_b/routes/router_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Base API URL — empty string in open-source mode (YOUR_BASE_URL placeholder)
String get baseApiUrl {
  final value = dotenv.env['BASE_URL'] ?? '';
  return (value.isEmpty || value.startsWith('YOUR_')) ? '' : value;
}

/// App's API helper provider with auth interceptor
/// Handles all API calls including token refresh internally
final _appApiHelperProvider = Provider<ApiHelper>((ref) {
  final preferences = ref.watch(preferenceManagerProvider);
  final secureStorage = ref.watch(securePreferencesProvider);

  final headerInterceptor = HeaderInterceptor(preferences: preferences);

  return ApiHelper(
    dioHelper: DioHelper(
      baseUrl: baseApiUrl,
      timeoutDuration: const Duration(seconds: 30),
      showLogs: false,
      dioInterceptors: [
        // Must stay first: blocks every request in offline/demo mode.
        OfflineApiBlocker(),
        headerInterceptor,
        AuthInterceptor(
          securePreferences: secureStorage,
          baseUrl: baseApiUrl,
          refreshEndpoint: ApiEndpoints.authRefresh,
          headerInterceptor:
              headerInterceptor, // for refresh call may require tenet id and all.
          onLogout: () async {
            ref.read(authStateProvider.notifier).setLoggedOut();
          },
          onSessionExpired: () async {
            final ctx = navigatorKey.currentContext;
            await Future.wait([
              secureStorage.remove(StorageKeys.authAccessToken),
              secureStorage.remove(StorageKeys.authRefreshToken),
              preferences.removePreference(StorageKeys.authExpiresIn),
              preferences.removePreference(StorageKeys.authRole),
              preferences.removePreference(StorageKeys.authIsAdmin),
              preferences.removePreference(StorageKeys.authUserId),
              preferences.saveBool(StorageKeys.authIsLoggedIn, false),
              preferences.removePreference(
                StorageKeys.defectReportLastSelectedLocation,
              ),
              LocalitySelectionController.clearAllPersistedData(preferences),
            ]);
            ref.read(authStateProvider.notifier).setLoggedOut();
            if (ctx != null && ctx.mounted) SessionExpireDialog.show(ctx);
          },
        ),
      ],
    ),
    // A fixed text: this runs before the app's translations are loaded.
    fallbackErrorMessage:
        'Ein Fehler ist aufgetreten. Bitte versuchen Sie es später erneut.',
  );
});

/// Backs [analyticsServiceProvider] with a real Matomo tracker. Tracking is
/// live only while BOTH the tenant's analytics config resolves as enabled
/// (fails silently/no-ops when disabled or unreachable — see
/// [AnalyticsConfigRepositoryImpl]) AND the user currently has analytics
/// consent granted (see [analyticsConsentProvider]) — re-evaluated on every
/// change to either, since consent can be revoked/re-granted later from
/// Settings, not just decided once at the initial prompt. `init` itself only
/// runs the first time both are true (idempotent after that — see
/// [MatomoAnalyticsService.init]); [MatomoAnalyticsService.setEnabled] is
/// what actually turns tracking on/off from then on. Also keeps the
/// `userType` custom dimension in sync with the current auth role.
final _matomoAnalyticsServiceProvider = Provider<AnalyticsService>((ref) {
  final service = MatomoAnalyticsService();

  void applyState() {
    final consent = ref.read(analyticsConsentProvider);
    final config = ref.read(analyticsConfigProvider).value;
    final shouldTrack = consent == true && config != null && config.isEnabled;

    service.setEnabled(shouldTrack);
    if (!shouldTrack) return;

    service.init(
      url: config.matomoUrl,
      siteId: config.siteId,
      tokenAuth: config.tokenAuth,
      contentBaseUrl: config.contentBaseUrl,
    );
    service.setUserType(
      dimensionId: AnalyticsConstants.userTypeDimensionId,
      value: _currentUserType(ref),
    );
  }

  ref.listen(
    analyticsConfigProvider,
    (previous, next) => applyState(),
    fireImmediately: true,
  );
  ref.listen(
    analyticsConsentProvider,
    (previous, next) => applyState(),
    fireImmediately: true,
  );

  ref.listen(authStateProvider, (previous, next) {
    service.setUserType(
      dimensionId: AnalyticsConstants.userTypeDimensionId,
      value: _currentUserType(ref),
    );
  });

  return service;
});

/// The real backend role slug (`super_admin`, `city_admin`, `citizen`,
/// `tourist`, ...) rather than a collapsed admin/citizen flag — so Matomo's
/// `userType` dimension can segment by the user's actual role, not just
/// whether they're staff. Falls back to [UserRole.guest]'s value when no
/// role is persisted (logged out / guest session).
String _currentUserType(Ref ref) {
  final preferences = ref.read(preferenceManagerProvider);
  final roleValue = preferences.getStringOrNull(StorageKeys.authRole);
  return roleValue ?? UserRole.guest.value;
}

/// Onboarding config comes from the backend. In offline/demo mode there is
/// no backend, so the requests fail fast without a network call and the
/// sign-in/sign-up screens fall back to their built-in default fields.
class _OfflineOnboardingService extends OnboardingService {
  _OfflineOnboardingService({required super.apiHelper});

  @override
  Future<Either<Exception, OnboardingScreensResponseModel>>
  getScreens() async =>
      Left(Exception('Onboarding is not available in offline mode'));

  @override
  Future<Either<Exception, OnboardingScreenFieldsResponseModel>>
  getScreenFields(String screenType) async =>
      Left(Exception('Onboarding is not available in offline mode'));
}

/// Profile image upload/delete in offline/demo mode: nothing is sent; the
/// call reports success without a new image URL, so the profile keeps its
/// current picture.
class _OfflineImageUploadService extends ImageUploadService {
  _OfflineImageUploadService({required super.apiHelper});

  @override
  Future<Either<Exception, ImageUploadResponseModel>> uploadImage(
    ImageUploadRequestModel params,
  ) async => Right(ImageUploadResponseModel(success: true));

  @override
  Future<Either<Exception, void>> deleteImage(
    ImageDeleteRequestModel params,
  ) async => const Right(null);
}

final appProviderOverrides = [
  apiHelperProvider.overrideWith((ref) => ref.watch(_appApiHelperProvider)),
  imageUploadServiceProvider.overrideWith(
    (ref) => isLiveMode
        ? ImageUploadService(apiHelper: ref.read(apiHelperProvider))
        : _OfflineImageUploadService(apiHelper: ref.read(apiHelperProvider)),
  ),
  onboardingServiceProvider.overrideWith(
    (ref) => isLiveMode
        ? OnboardingService(apiHelper: ref.read(apiHelperProvider))
        : _OfflineOnboardingService(apiHelper: ref.read(apiHelperProvider)),
  ),
  analyticsServiceProvider.overrideWith(
    (ref) => ref.watch(_matomoAnalyticsServiceProvider),
  ),
];
