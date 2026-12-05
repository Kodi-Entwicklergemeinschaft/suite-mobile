import 'package:common_components/common_components.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/auth/ui/change_email_screen.dart';
import 'package:template_b/feat/auth/ui/change_password_screen.dart';
import 'package:template_b/feat/auth/ui/forgot_password_screen.dart';
import 'package:template_b/feat/auth/ui/signin_screen.dart';
import 'package:template_b/feat/auth/ui/signup_screen.dart';
import 'package:template_b/feat/auth/ui/verify_email_change_screen.dart';
import 'package:template_b/feat/bottom_navigation/presentation/bottom_navigation.dart';
import 'package:template_b/feat/contact/presentation/contact_screen.dart';
import 'package:template_b/feat/dashbboard/presentation/dashboard_screen.dart';
import 'package:template_b/feat/fav/presentation/fav_screen.dart';
import 'package:template_b/feat/feedback/presentation/feedback_screen.dart';
import 'package:template_b/feat/home/ui/home_screen.dart';
import 'package:template_b/feat/linkhub_service/data/model/linkhub_service_model.dart';
import 'package:template_b/feat/linkhub_service/presentation/linkhub_screen.dart';
import 'package:template_b/feat/listing/presentation/screens/creator_listings_screen.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_detail_screen.dart';
import 'package:template_b/feat/listing/presentation/screens/listing_screen.dart';
import 'package:template_b/feat/listing_filters/controllers/listing_filter_selection_state.dart';
import 'package:template_b/feat/listing_filters/presentation/screens/listing_filters_screen.dart';
import 'package:template_b/feat/locality/presentation/generic_locality_service_screen.dart';
import 'package:template_b/feat/onboarding/presentation/template_b_onboarding_screen.dart';
import 'package:template_b/feat/parking/presentation/parking_screen.dart';
import 'package:template_b/feat/profile/presentation/screens/edit_profile_screen.dart';
import 'package:template_b/feat/profile/presentation/screens/help_support_screen.dart';
import 'package:template_b/feat/profile/presentation/screens/legal_screen.dart';
import 'package:template_b/feat/profile/presentation/screens/my_profile_screen.dart';
import 'package:template_b/feat/profile/presentation/screens/profile_settings_screen.dart';
import 'package:template_b/feat/services/presentation/screens/locality_filter_screen.dart';
import 'package:template_b/feat/services/presentation/services_screen.dart';
import 'package:template_b/feat/settings/presentation/select_language_screen.dart';
import 'package:template_b/feat/settings/presentation/settings_screen.dart';
import 'package:template_b/feat/splash/presentation/splash_screen.dart';
import 'package:template_b/feat/sub_service/presentation/sub_service_screen.dart';
import 'package:template_b/feat/upload_ad/presentation/upload_ad_screen.dart';
import 'package:template_b/routes/app_routes.dart';

class _State extends Mock implements GoRouterState {}

class _Ctx extends Fake implements BuildContext {}

/// Flattens the route table (including nested routes) by route name.
Map<String, GoRoute> _byName() {
  final out = <String, GoRoute>{};
  void walk(List<RouteBase> routes) {
    for (final r in routes) {
      if (r is GoRoute) {
        if (r.name != null) out[r.name!] = r;
        walk(r.routes);
      }
    }
  }

  walk(appRoute);
  return out;
}

Widget _build(AppRouteConstants route, {Object? extra, String query = ''}) {
  final state = _State();
  when(() => state.extra).thenReturn(extra);
  when(() => state.uri).thenReturn(Uri.parse('${route.path}$query'));
  final r = _byName()[route.name];
  expect(r, isNotNull, reason: '${route.name} must be registered');
  return r!.builder!(_Ctx(), state);
}

void main() {
  group('static routes build their screens', () {
    final cases = <AppRouteConstants, Type>{
      AppRouteConstants.splash: SplashScreen,
      AppRouteConstants.onboarding: TemplateBOnboardingScreen,
      AppRouteConstants.signIn: SignInScreen,
      AppRouteConstants.signUp: SignUpScreen,
      AppRouteConstants.forgotPassword: ForgotPasswordScreen,
      AppRouteConstants.bottomNavigation: BottomNavigation,
      AppRouteConstants.home: HomeScreen,
      AppRouteConstants.services: ServiceScreen,
      AppRouteConstants.myProfile: MyProfileScreen,
      AppRouteConstants.editProfile: EditProfileScreen,
      AppRouteConstants.profileSettings: ProfileSettingsScreen,
      AppRouteConstants.changePassword: ChangePasswordScreen,
      AppRouteConstants.changeEmail: ChangeEmailScreen,
      AppRouteConstants.legal: LegalScreen,
      AppRouteConstants.changeLanguage: SelectLanguageScreen,
      AppRouteConstants.uploadAd: UploadAdScreen,
      AppRouteConstants.feedback: FeedbackScreen,
      AppRouteConstants.contact: ContactScreen,
      AppRouteConstants.localityFilter: LocalityFilterScreen,
    };
    cases.forEach((route, type) {
      test(route.name, () {
        expect(_build(route).runtimeType, type);
      });
    });
  });

  group('routes that read extra', () {
    test('sub_service passes its params through', () {
      final params = SubServiceScreenParams(title: 'Hub');
      final w = _build(AppRouteConstants.subService, extra: params);
      expect((w as SubServiceScreen).params, same(params));
    });

    test('help_support passes its params through', () {
      final params = HelpSupportScreenParams(title: 'Help');
      final w = _build(AppRouteConstants.helpSupport, extra: params);
      expect((w as HelpSupportScreen).params, same(params));
    });

    test('web view and pdf viewer receive their params', () {
      final web = CommonWebViewWidgetParams(url: 'https://x.de', title: 'x');
      expect(
        (_build(AppRouteConstants.commonWebView, extra: web)
                as CommonWebViewWidget)
            .params,
        same(web),
      );
      final pdf = CommonPdfViewerWidgetParams(
        url: 'https://x.de/a.pdf',
        title: 'p',
      );
      expect(
        (_build(AppRouteConstants.commonPdfViewer, extra: pdf)
                as CommonPdfViewerWidget)
            .params,
        same(pdf),
      );
    });

    test('change email verify gets the new address', () {
      final w = _build(AppRouteConstants.changeEmailVerify, extra: 'n@x.de');
      expect((w as VerifyEmailChangeScreen).newEmail, 'n@x.de');
    });

    test('settings hides profile settings only when extra is true', () {
      expect(
        (_build(AppRouteConstants.settings) as SettingsScreen)
            .showProfileSettings,
        isTrue,
      );
      expect(
        (_build(AppRouteConstants.settings, extra: true) as SettingsScreen)
            .showProfileSettings,
        isFalse,
      );
    });

    test('dashboard and parking read an optional title map', () {
      expect(
        (_build(AppRouteConstants.dashboardScreen, extra: {'title': 'D'})
                as DashboardScreen)
            .title,
        'D',
      );
      expect(
        (_build(AppRouteConstants.dashboardScreen) as DashboardScreen).title,
        isNull,
      );
      expect(
        (_build(AppRouteConstants.parking, extra: {'title': 'P'})
                as ParkingScreen)
            .title,
        'P',
      );
      expect(
        (_build(AppRouteConstants.parking, extra: 'not a map') as ParkingScreen)
            .title,
        isNull,
      );
    });

    test('favourites reads an optional title map', () {
      expect(
        (_build(AppRouteConstants.favourites, extra: {'title': 'F'})
                as FavScreen)
            .title,
        'F',
      );
      expect((_build(AppRouteConstants.favourites) as FavScreen).title, isNull);
    });

    test('listing accepts typed params or a raw config map', () {
      final typed = ListingScreenParams(categorySlug: 'cars');
      expect(
        (_build(AppRouteConstants.featureListing, extra: typed)
                as ListingScreen)
            .params,
        same(typed),
      );
      final fromMap =
          (_build(
                    AppRouteConstants.featureListing,
                    extra: <String, dynamic>{
                      'category': 'bikes',
                      'title': 'Bikes',
                    },
                  )
                  as ListingScreen)
              .params!;
      expect(fromMap.categorySlug, 'bikes');
      expect(fromMap.title, 'Bikes');
      final empty =
          (_build(AppRouteConstants.featureListing) as ListingScreen).params!;
      expect(empty.categorySlug, '');
    });

    test('listing detail takes typed params, raw map or ?id= query', () {
      var w =
          _build(
                AppRouteConstants.featureListingDetail,
                extra: ListingDetailScreenParams(listingId: 'a', bySlug: true),
              )
              as ListingDetailScreen;
      expect((w.listingId, w.bySlug), ('a', true));

      w =
          _build(
                AppRouteConstants.featureListingDetail,
                extra: <String, dynamic>{'listingId': 'm'},
              )
              as ListingDetailScreen;
      expect((w.listingId, w.bySlug), ('m', false));

      w =
          _build(
                AppRouteConstants.featureListingDetail,
                query: '?id=q1&bySlug=true',
              )
              as ListingDetailScreen;
      expect((w.listingId, w.bySlug), ('q1', true));

      w =
          _build(AppRouteConstants.featureListingDetail, query: '?id=q2')
              as ListingDetailScreen;
      expect((w.listingId, w.bySlug), ('q2', false));

      // extra id wins over the query parameter
      w =
          _build(
                AppRouteConstants.featureListingDetail,
                extra: <String, dynamic>{'listingId': 'keep'},
                query: '?id=ignored',
              )
              as ListingDetailScreen;
      expect(w.listingId, 'keep');
    });

    test('creator listings receive their params', () {
      final params = CreatorListingsScreenParams(userId: 'u1');
      final w =
          _build(AppRouteConstants.creatorListings, extra: params)
              as CreatorListingsScreen;
      expect(w.params, same(params));
    });

    test('locality routes read the service slug and keep their own name', () {
      final a =
          _build(
                AppRouteConstants.localityService,
                extra: <String, dynamic>{'serviceSlug': 'waste'},
              )
              as GenericLocalityServiceScreen;
      expect(a.serviceSlug, 'waste');
      expect(a.screenName, AppRouteConstants.localityService.name);

      final b =
          _build(AppRouteConstants.locationSelectionDefectReport)
              as GenericLocalityServiceScreen;
      expect(b.serviceSlug, isNull);
      expect(
        b.screenName,
        AppRouteConstants.locationSelectionDefectReport.name,
      );

      final c =
          _build(
                AppRouteConstants.locationSelectionDefectReport,
                extra: <String, dynamic>{'serviceSlug': 'defect'},
              )
              as GenericLocalityServiceScreen;
      expect(c.serviceSlug, 'defect');
    });

    test('listing filters receive their params', () {
      final params = ListingFiltersScreenParams(
        filterGroups: const [],
        initialSelected: const ListingFilterSelectionState(),
        onApply: (_) {},
      );
      final w =
          _build(AppRouteConstants.listingFilters, extra: params)
              as ListingFiltersScreen;
      expect(w.params, same(params));
    });

    test('linkhub receives its service model', () {
      const service = LinkhubServiceModel(
        id: '1',
        title: 'T',
        variant: 'list',
        groups: [],
        links: [],
      );
      final w =
          _build(AppRouteConstants.linkhubScreen, extra: service)
              as LinkhubScreen;
      expect(w.service, same(service));
    });
  });

  test('route table nests profile and settings sub routes', () {
    final byName = _byName();
    // sanity: nested profile routes were discovered by the flattening walk
    expect(byName.keys, contains(AppRouteConstants.legal.name));
    expect(byName.keys, contains(AppRouteConstants.changeLanguage.name));
    expect(byName[AppRouteConstants.myProfile.name]!.routes, isNotEmpty);
  });
}
