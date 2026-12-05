import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';
import 'package:template_b/feat/home/state/home_state.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/data/models/profile_page_config_model.dart';
import 'package:template_b/feat/profile/presentation/screens/my_profile_screen.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

import '../../../../helpers/profile_ui_fakes.dart';
import '../../../../helpers/profile_ui_harness.dart';
import '../../../../helpers/screen_harness.dart';
import '../../../../helpers/small_features_fakes.dart' show FakeHomeNotifier;

void main() {
  setUpAll(initScreenHarness);

  late RecordingAnalytics analytics;
  late UiProfileNotifier profile;

  Future<GoRouter> pump(
    WidgetTester t, {
    bool loggedIn = true,
    ProfileState? state,
    HomeState? home,
    MyProfileScreen screen = const MyProfileScreen(),
    Brightness brightness = Brightness.light,
  }) async {
    analytics = RecordingAnalytics();
    profile = UiProfileNotifier(state);
    return t.pumpNamedScreen(
      screen,
      brightness: brightness,
      overrides: [
        ...await profileUiOverrides(loggedIn: loggedIn, analytics: analytics),
        profileControllerProvider.overrideWith(() => profile),
        homeProvider.overrideWith(() => FakeHomeNotifier(home)),
      ],
      stubNames: ['edit_profile', 'settings', 'sign_in', 'common_web_view'],
    );
  }

  testWidgets('guest sees sign in, settings and no profile card', (t) async {
    await pump(t, loggedIn: false);
    expect(find.text('sign_in'), findsOneWidget);
    expect(find.text('settings'), findsOneWidget);
    expect(find.text('sign_out'), findsNothing);
    await t.tap(find.text('sign_in'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('route:/sign_in')), findsOneWidget);
  });

  testWidgets('logged in shows profile card and navigates to edit', (t) async {
    await pump(
      t,
      state: ProfileState(
        data: ProfileModel(
          id: '1',
          displayName: 'Jane Doe',
          email: 'jane@x.de',
          avatarUrl: 'https://example.com/a.png',
        ),
      ),
    );
    expect(find.text('Jane Doe'), findsOneWidget);
    expect(find.text('jane@x.de'), findsOneWidget);
    await t.tap(find.text('Jane Doe'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('route:/edit_profile')), findsOneWidget);
  });

  testWidgets('settings tile tracks and navigates', (t) async {
    await pump(t);
    await t.tap(find.text('settings'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('route:/settings')), findsOneWidget);
    expect(analytics.sawAction('settings_open_click'), isTrue);
  });

  testWidgets('sign out asks for confirmation then logs out', (t) async {
    await pump(t);
    await t.tap(find.text('sign_out'));
    await t.pumpAndSettle();
    expect(find.text('logout_confirm'), findsOneWidget);
    expect(analytics.sawAction('signout_click'), isTrue);
    expect(profile.logoutCalls, 0);
    await t.tap(find.text('sign_out').last);
    await t.pumpAndSettle();
    expect(profile.logoutCalls, 1);
  });

  testWidgets('cancel in sign out sheet does not log out', (t) async {
    await pump(t);
    await t.tap(find.text('sign_out'));
    await t.pumpAndSettle();
    await t.tap(find.text('cancel'));
    await t.pumpAndSettle();
    expect(profile.logoutCalls, 0);
  });

  testWidgets('config items honour requireLogin', (t) async {
    final items = [
      ProfilePageItemModel(
        id: 'a',
        slug: 'open',
        title: 'Open item',
        action: ActionResponseModel(
          type: 'url_webview',
          config: ConfigResponseModel(url: 'https://x.de'),
        ),
      ),
      ProfilePageItemModel(
        id: 'b',
        slug: 'secret',
        title: 'Secret item',
        action: ActionResponseModel(
          type: 'url_webview',
          config: ConfigResponseModel(url: 'https://y.de', requireLogin: true),
        ),
      ),
      ProfilePageItemModel(id: 'c', title: 'No action'),
    ];
    await pump(
      t,
      loggedIn: false,
      state: ProfileState(profilePageItems: items),
    );
    expect(find.text('Open item'), findsOneWidget);
    expect(find.text('Secret item'), findsNothing);
    await t.tap(find.text('No action'));
    await t.pump();
    expect(analytics.sawAction('profile_item_open_click'), isTrue);
    await t.tap(find.text('Open item'));
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('route:/common_web_view')),
      findsOneWidget,
    );
  });

  testWidgets('logged in also sees requireLogin items', (t) async {
    await pump(
      t,
      state: ProfileState(
        profilePageItems: [
          ProfilePageItemModel(
            title: 'Secret item',
            action: ActionResponseModel(
              config: ConfigResponseModel(requireLogin: true),
            ),
          ),
        ],
      ),
    );
    expect(find.text('Secret item'), findsOneWidget);
  });

  testWidgets('faq entry opens web view', (t) async {
    await pump(t, home: HomeState(faqData: faqWithUrl('https://faq.de')));
    expect(find.text('FAQ title'), findsOneWidget);
    await t.tap(find.text('FAQ title'));
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('route:/common_web_view')),
      findsOneWidget,
    );
    expect(analytics.sawAction('faq_open_click'), isTrue);
  });

  testWidgets('no faq entry when url is empty', (t) async {
    await pump(t, home: HomeState(faqData: faqWithUrl('')));
    expect(find.text('FAQ title'), findsNothing);
  });

  testWidgets('pull to refresh reloads profile and config', (t) async {
    await pump(t);
    await t.fling(
      find.byType(SingleChildScrollView),
      const Offset(0, 300),
      1000,
    );
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(profile.getProfileCalls, 1);
    expect(profile.pageConfigCalls, 1);
  });

  testWidgets('themed background image follows brightness', (t) async {
    await pump(
      t,
      screen: const MyProfileScreen(
        showBgImage: true,
        lightBgImage: 'https://example.com/light.png',
        darkBgImage: 'https://example.com/dark.png',
      ),
    );
    expect(find.byType(Image), findsWidgets);
    await pump(
      t,
      brightness: Brightness.dark,
      screen: const MyProfileScreen(showBgImage: true, darkBgImage: ''),
    );
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('bg image enabled without url renders nothing extra', (t) async {
    await pump(t, screen: const MyProfileScreen(showBgImage: true));
    expect(find.byType(Image), findsNothing);
  });
}
