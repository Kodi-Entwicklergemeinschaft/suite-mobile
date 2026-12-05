import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:template_b/core/providers/auth_state_provider.dart';
import 'package:template_b/feat/common_drawer/app_drawer.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/data/models/profile_page_config_model.dart';
import 'package:template_b/feat/profile/presentation/widgets/profile_card_widget.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';
import 'package:template_b/routes/app_routes.dart';

import '../../helpers/home_nav_fakes.dart';
import '../../helpers/screen_harness.dart';
import '../../helpers/small_features_fakes.dart'
    show FakeAuthNotifier, FakeProfileNotifier;

class _Profile extends FakeProfileNotifier {
  _Profile(super.initial);
  int logouts = 0;
  @override
  Future<void> logout() async => logouts++;
}

void main() {
  late RecordingAnalytics analytics;
  late RecordingTemplateBHandler handler;
  late _Profile profile;

  setUpAll(initScreenHarness);

  setUp(() {
    analytics = RecordingAnalytics();
    handler = RecordingTemplateBHandler();
  });

  Future<GoRouter> pump(
    WidgetTester t,
    ProfileState state, {
    bool loggedIn = false,
  }) async {
    profile = _Profile(state);
    final router = await t.pumpScreenNamed(
      Consumer(
        builder: (context, ref, _) => Scaffold(
          drawer: buildAppDrawer(context, ref),
          body: const SizedBox(),
        ),
      ),
      overrides: [
        profileControllerProvider.overrideWith(() => profile),
        authStateProvider.overrideWith(() => FakeAuthNotifier(loggedIn)),
        analyticsServiceProvider.overrideWithValue(analytics),
        recordingHandlerOverride(handler),
      ],
      namedRoutes: [
        AppRouteConstants.editProfile.name,
        AppRouteConstants.helpSupport.name,
        AppRouteConstants.settings.name,
        AppRouteConstants.profileSettings.name,
        AppRouteConstants.signIn.name,
      ],
    );
    t.state<ScaffoldState>(find.byType(Scaffold).last).openDrawer();
    await t.pumpAndSettle();
    return router;
  }

  String loc(AppRouteConstants r) => '/${r.name}';

  ProfileState loggedInState({List<ProfilePageItemModel> items = const []}) =>
      ProfileState(
        data: ProfileModel(firstName: 'Jane', lastName: 'Roe', email: 'j@x.io'),
        profilePageItems: items,
      );

  testWidgets('help & support navigates and logs event', (t) async {
    final router = await pump(t, ProfileState());
    await t.tap(find.text('help_support'));
    await t.pumpAndSettle();
    expect(router.currentLocation, loc(AppRouteConstants.helpSupport));
    expect(analytics.events.single.action, 'help_support_open_click');
    expect(analytics.events.single.name, 'app_drawer');
  });

  testWidgets('settings navigates with hide-profile-settings extra', (t) async {
    final router = await pump(t, ProfileState());
    await t.tap(find.text('settings'));
    await t.pumpAndSettle();
    expect(router.currentLocation, loc(AppRouteConstants.settings));
    expect(analytics.events.single.action, 'settings_open_click');
  });

  testWidgets('guest sign in pushes sign-in route', (t) async {
    final router = await pump(t, ProfileState());
    await t.tap(find.text('sign_in'));
    await t.pumpAndSettle();
    expect(router.currentLocation, loc(AppRouteConstants.signIn));
  });

  testWidgets('logged in: profile settings navigates', (t) async {
    final router = await pump(t, loggedInState(), loggedIn: true);
    await t.tap(find.text('profile_settings'));
    await t.pumpAndSettle();
    expect(router.currentLocation, loc(AppRouteConstants.profileSettings));
    expect(analytics.events.single.action, 'profile_settings_open_click');
  });

  testWidgets('logged in: profile card opens edit profile', (t) async {
    final router = await pump(t, loggedInState(), loggedIn: true);
    expect(find.text('Jane Roe'), findsOneWidget);
    await t.tap(find.byType(ProfileCardWidget));
    await t.pumpAndSettle();
    expect(router.currentLocation, loc(AppRouteConstants.editProfile));
  });

  testWidgets('logged in: logout asks for confirmation then logs out', (
    t,
  ) async {
    await pump(t, loggedInState(), loggedIn: true);
    await t.tap(find.text('logout'));
    await t.pumpAndSettle();
    expect(find.text('logout_confirm'), findsOneWidget);
    expect(profile.logouts, 0);
    await t.tap(find.text('sign_out').last);
    await t.pumpAndSettle();
    expect(profile.logouts, 1);
  });

  testWidgets('cancelling logout confirmation does not log out', (t) async {
    await pump(t, loggedInState(), loggedIn: true);
    await t.tap(find.text('logout'));
    await t.pumpAndSettle();
    await t.tap(find.text('cancel'));
    await t.pumpAndSettle();
    expect(profile.logouts, 0);
  });

  testWidgets('CMS items: icon, analytics and action execution', (t) async {
    await pump(
      t,
      ProfileState(
        profilePageItems: [
          ProfilePageItemModel(
            id: 'p1',
            slug: 'faq',
            title: 'FAQ',
            icon: 'http://img/faq.png',
            action: ActionResponseModel(type: 'feature', target: 'faq'),
          ),
          ProfilePageItemModel(id: 'p2', title: 'Plain'),
          ProfilePageItemModel(slug: null, id: null, title: null, icon: ''),
        ],
      ),
    );
    expect(find.byType(CommonImage), findsWidgets); // CMS icon rendered
    await t.tap(find.text('FAQ'));
    await t.pumpAndSettle();
    expect(handler.calls, hasLength(1));
    expect(handler.calls.single.title, 'FAQ');
    expect(analytics.events.single.action, 'profile_item_open_click');
    expect(analytics.events.single.name, 'faq');

    t.state<ScaffoldState>(find.byType(Scaffold).last).openDrawer();
    await t.pumpAndSettle();
    await t.tap(find.text('Plain'));
    await t.pumpAndSettle();
    expect(handler.calls, hasLength(1)); // no action -> nothing executed
    expect(analytics.events.last.name, 'p2'); // falls back to id
  });
}
