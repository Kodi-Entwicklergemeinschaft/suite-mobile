import 'package:go_router/go_router.dart';
import 'package:template_b/feat/bottom_navigation/presentation/bottom_navigation.dart';
import 'package:template_b/feat/connectivity/presentation/connectivity_screen.dart';
import 'package:template_b/feat/contact/presentation/contact_screen.dart';
import 'package:template_b/feat/linkhub_service/data/model/linkhub_service_model.dart';
import 'package:template_b/feat/linkhub_service/presentation/linkhub_screen.dart';
import 'package:template_b/feat/locality/presentation/generic_locality_service_screen.dart';
import 'package:template_b/feat/showcase_service/routes/showcase_service_routes.dart';
import 'package:template_b/feat/feedback/presentation/feedback_screen.dart';
import 'package:template_b/feat/dashbboard/presentation/dashboard_screen.dart';
import 'package:template_b/feat/parking/presentation/parking_screen.dart';
import 'package:template_b/feat/home/ui/home_screen.dart';
import 'package:template_b/feat/profile/presentation/screens/edit_profile_screen.dart';
import 'package:template_b/feat/profile/presentation/screens/my_profile_screen.dart';
import 'package:template_b/feat/profile/presentation/screens/profile_settings_screen.dart';
import 'package:template_b/feat/auth/ui/change_password_screen.dart';
import 'package:template_b/feat/auth/ui/change_email_screen.dart';
import 'package:template_b/feat/auth/ui/verify_email_change_screen.dart';
import 'package:template_b/feat/profile/presentation/screens/legal_screen.dart';
import 'package:template_b/feat/profile/presentation/screens/help_support_screen.dart';
import 'package:template_b/feat/services/presentation/services_screen.dart';
import 'package:template_b/feat/sub_service/presentation/sub_service_screen.dart';
import 'package:template_b/feat/settings/presentation/settings_screen.dart';
import 'package:template_b/feat/settings/presentation/select_language_screen.dart';
import 'package:template_b/feat/splash/presentation/splash_screen.dart';
import 'package:template_b/feat/onboarding/presentation/template_b_onboarding_screen.dart';
import 'package:template_b/feat/auth/ui/signin_screen.dart';
import 'package:template_b/feat/auth/ui/signup_screen.dart';
import 'package:template_b/feat/auth/ui/forgot_password_screen.dart';
import 'package:common_components/src/widgets/common_web_view_widget/common_web_view_widget.dart';
import 'package:common_components/src/widgets/common_pdf_viewer_widget/common_pdf_viewer_widget.dart';
import 'package:template_b/feat/upload_ad/presentation/upload_ad_screen.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_screen.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_detail_screen.dart';
import 'package:template_b/feat/listing/presentation/screens/creator_listings_screen.dart';
import 'package:template_b/feat/fav/presentation/fav_screen.dart';
import 'package:template_b/feat/listing_filters/presentation/screens/listing_filters_screen.dart';
import 'package:template_b/feat/services/presentation/screens/locality_filter_screen.dart';

enum AppRouteConstants {
  splash('splash', "/splash"),
  onboarding('onboarding', '/onboarding'),
  signIn('sign_in', '/sign_in'),
  signUp('sign_up', '/sign_up'),
  forgotPassword('forgot_password', '/forgot_password'),
  bottomNavigation('bottom_navigation', "/bottom_navigation"),
  subService('sub_service', '/sub_service'),
  commonWebView('common_web_view', '/common_web_view'),
  services('services', "/services"),
  home('home', "/home"),
  myProfile('profile', '/profile'),
  editProfile('edit_profile', '/edit'),
  profileSettings('profile_settings', '/profile-settings'),
  changePassword('change_password', '/change-password'),
  changeEmail('change_email', '/change-email'),
  changeEmailVerify('change_email_verify', '/change-email/verify'),
  legal('legal', '/legal'),
  helpSupport('help_support', '/help_support'),
  settings('settings', '/settings'),
  changeLanguage('change_language', '/change-language'),
  uploadAd('upload_ad', '/upload_ad'),
  dashboardScreen("dashboard", "/dashboard"),
  parking('parking', '/parking'),
  feedback('feedback', "/feedback"),
  contact('feature_contact', '/feature_contact'),
  featureListing('category', '/listings'),
  featureListingDetail('listing_detail', '/listing_detail'),
  creatorListings('creator_listings', '/creator_listings'),
  favourites('favourites', '/favourites'),
  listingFilters('listing_filters', '/listing_filters'),
  localityFilter('locality_filter', '/locality_filter'),
  linkhubScreen('linkhub-screen', '/linkhub/screen'),
  commonPdfViewer('common_pdf_viewer', '/common_pdf_viewer'),
  locationSelectionDefectReport(
    'defect-report-location',
    '/defect-report/location',
  ),
  localityService('locality-selection', '/locality/location');

  final String name;
  final String path;
  const AppRouteConstants(this.name, this.path);
}

List<GoRoute> appRoute = [
  GoRoute(
    path: AppRouteConstants.splash.path,
    name: AppRouteConstants.splash.name,
    builder: (context, state) => const SplashScreen(),
  ),
  GoRoute(
    path: AppRouteConstants.onboarding.path,
    name: AppRouteConstants.onboarding.name,
    builder: (context, state) => const TemplateBOnboardingScreen(),
  ),
  GoRoute(
    path: AppRouteConstants.signIn.path,
    name: AppRouteConstants.signIn.name,
    builder: (context, state) => const SignInScreen(),
  ),
  GoRoute(
    path: AppRouteConstants.signUp.path,
    name: AppRouteConstants.signUp.name,
    builder: (context, state) => const SignUpScreen(),
  ),
  GoRoute(
    path: AppRouteConstants.forgotPassword.path,
    name: AppRouteConstants.forgotPassword.name,
    builder: (context, state) => const ForgotPasswordScreen(),
  ),
  GoRoute(
    path: AppRouteConstants.bottomNavigation.path,
    name: AppRouteConstants.bottomNavigation.name,
    builder: (context, state) => const BottomNavigation(),
  ),
  GoRoute(
    name: AppRouteConstants.home.name,
    path: AppRouteConstants.home.path,
    builder: (context, state) => const HomeScreen(),
  ),

  GoRoute(
    name: AppRouteConstants.services.name,
    path: AppRouteConstants.services.path,
    builder: (context, state) => ServiceScreen(params: ServiceScreenParams()),
  ),

  GoRoute(
    name: AppRouteConstants.subService.name,
    path: AppRouteConstants.subService.path,
    builder: (context, state) =>
        SubServiceScreen(params: state.extra as SubServiceScreenParams),
  ),

  GoRoute(
    name: AppRouteConstants.helpSupport.name,
    path: AppRouteConstants.helpSupport.path,
    builder: (context, state) =>
        HelpSupportScreen(params: state.extra as HelpSupportScreenParams),
  ),

  GoRoute(
    name: AppRouteConstants.commonWebView.name,
    path: AppRouteConstants.commonWebView.path,
    builder: (context, state) =>
        CommonWebViewWidget(params: state.extra as CommonWebViewWidgetParams),
  ),
  GoRoute(
    name: AppRouteConstants.commonPdfViewer.name,
    path: AppRouteConstants.commonPdfViewer.path,
    builder: (context, state) => CommonPdfViewerWidget(
      params: state.extra as CommonPdfViewerWidgetParams,
    ),
  ),
  GoRoute(
    name: AppRouteConstants.myProfile.name,
    path: AppRouteConstants.myProfile.path,
    builder: (context, state) => const MyProfileScreen(),
    routes: [
      GoRoute(
        name: AppRouteConstants.editProfile.name,
        path: AppRouteConstants.editProfile.path,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        name: AppRouteConstants.profileSettings.name,
        path: AppRouteConstants.profileSettings.path,
        builder: (context, state) => const ProfileSettingsScreen(),
      ),
      GoRoute(
        name: AppRouteConstants.changePassword.name,
        path: AppRouteConstants.changePassword.path,
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        name: AppRouteConstants.changeEmail.name,
        path: AppRouteConstants.changeEmail.path,
        builder: (context, state) => const ChangeEmailScreen(),
      ),
      GoRoute(
        name: AppRouteConstants.changeEmailVerify.name,
        path: AppRouteConstants.changeEmailVerify.path,
        builder: (context, state) =>
            VerifyEmailChangeScreen(newEmail: state.extra as String),
      ),
      GoRoute(
        name: AppRouteConstants.legal.name,
        path: AppRouteConstants.legal.path,
        builder: (context, state) => const LegalScreen(),
      ),
    ],
  ),
  GoRoute(
    name: AppRouteConstants.settings.name,
    path: AppRouteConstants.settings.path,
    builder: (context, state) =>
        SettingsScreen(showProfileSettings: state.extra != true),
    routes: [
      GoRoute(
        name: AppRouteConstants.changeLanguage.name,
        path: AppRouteConstants.changeLanguage.path,
        builder: (context, state) => const SelectLanguageScreen(),
      ),
    ],
  ),
  GoRoute(
    name: AppRouteConstants.dashboardScreen.name,
    path: AppRouteConstants.dashboardScreen.path,
    builder: (context, state) {
      final extra = state.extra;
      final title = extra is Map ? extra['title'] as String? : null;
      return DashboardScreen(title: title);
    },
  ),
  GoRoute(
    name: AppRouteConstants.parking.name,
    path: AppRouteConstants.parking.path,
    builder: (context, state) {
      final extra = state.extra;
      final title = extra is Map ? extra['title'] as String? : null;
      return ParkingScreen(title: title);
    },
  ),
  GoRoute(
    name: AppRouteConstants.uploadAd.name,
    path: AppRouteConstants.uploadAd.path,
    builder: (context, state) => const UploadAdScreen(),
  ),

  GoRoute(
    name: AppRouteConstants.feedback.name,
    path: AppRouteConstants.feedback.path,
    builder: (context, state) => const FeedbackScreen(),
  ),

  GoRoute(
    name: AppRouteConstants.contact.name,
    path: AppRouteConstants.contact.path,
    builder: (context, state) => const ContactScreen(),
  ),

  GoRoute(
    name: AppRouteConstants.featureListing.name,
    path: AppRouteConstants.featureListing.path,
    builder: (context, state) {
      final params = state.extra is ListingScreenParams
          ? state.extra as ListingScreenParams
          : ListingScreenParams.fromRawConfig(
              state.extra as Map<String, dynamic>?,
            );
      return ListingScreen(params: params);
    },
  ),

  GoRoute(
    name: AppRouteConstants.featureListingDetail.name,
    path: AppRouteConstants.featureListingDetail.path,
    builder: (context, state) {
      final extra = state.extra;
      var params = extra is ListingDetailScreenParams
          ? extra
          : ListingDetailScreenParams.fromRawConfig(
              extra is Map<String, dynamic> ? extra : null,
            );
      // Also accept a `?id=` query parameter (template_c convention).
      final queryId = state.uri.queryParameters['id'] ?? '';
      if (params.listingId.isEmpty && queryId.isNotEmpty) {
        params = ListingDetailScreenParams(
          listingId: queryId,
          bySlug: state.uri.queryParameters['bySlug'] == 'true',
        );
      }
      return ListingDetailScreen(
        listingId: params.listingId,
        bySlug: params.bySlug,
      );
    },
  ),

  GoRoute(
    name: AppRouteConstants.creatorListings.name,
    path: AppRouteConstants.creatorListings.path,
    builder: (context, state) => CreatorListingsScreen(
      params: state.extra as CreatorListingsScreenParams,
    ),
  ),

  GoRoute(
    name: AppRouteConstants.localityService.name,
    path: AppRouteConstants.localityService.path,
    builder: (context, state) {
      final extra = state.extra;
      final serviceSlug = extra is Map<String, dynamic>
          ? extra['serviceSlug'] as String?
          : null;
      return GenericLocalityServiceScreen(
        serviceSlug: serviceSlug,
        screenName: AppRouteConstants.localityService.name,
      );
    },
  ),

  GoRoute(
    name: AppRouteConstants.locationSelectionDefectReport.name,
    path: AppRouteConstants.locationSelectionDefectReport.path,
    builder: (context, state) {
      final extra = state.extra;
      final serviceSlug = extra is Map<String, dynamic>
          ? extra['serviceSlug'] as String?
          : null;
      return GenericLocalityServiceScreen(
        serviceSlug: serviceSlug,
        screenName: AppRouteConstants.locationSelectionDefectReport.name,
      );
    },
  ),

  GoRoute(
    name: AppRouteConstants.favourites.name,
    path: AppRouteConstants.favourites.path,
    builder: (context, state) {
      final extra = state.extra;
      final title = extra is Map<String, dynamic>
          ? extra['title'] as String?
          : null;
      return FavScreen(title: title);
    },
  ),

  GoRoute(
    name: AppRouteConstants.listingFilters.name,
    path: AppRouteConstants.listingFilters.path,
    builder: (context, state) =>
        ListingFiltersScreen(params: state.extra as ListingFiltersScreenParams),
  ),

  GoRoute(
    name: AppRouteConstants.localityFilter.name,
    path: AppRouteConstants.localityFilter.path,
    builder: (context, state) => const LocalityFilterScreen(),
  ),

  GoRoute(
    path: AppRouteConstants.linkhubScreen.path,
    name: AppRouteConstants.linkhubScreen.name,
    builder: (context, state) =>
        LinkhubScreen(service: state.extra as LinkhubServiceModel),
  ),
  ...showcaseServiceRoutes,
];
