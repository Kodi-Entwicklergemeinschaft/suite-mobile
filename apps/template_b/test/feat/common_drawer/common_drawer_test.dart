import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/feat/common_drawer/app_drawer.dart';
import 'package:template_b/feat/common_drawer/common_drawer.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/data/models/profile_page_config_model.dart';
import 'package:template_b/feat/profile/presentation/widgets/profile_card_widget.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

import '../../helpers/profile_l10n.dart';
import '../../helpers/profile_prefs.dart';

class _FakeProfileNotifier extends ProfileNotifier {
  _FakeProfileNotifier(this.initial);
  final ProfileState initial;
  @override
  ProfileState build() => initial;
}

Future<void> _openDrawer(WidgetTester tester) async {
  tester.state<ScaffoldState>(find.byType(Scaffold).last).openDrawer();
  await tester.pumpAndSettle();
}

Widget _hostWithDrawer(Widget drawer) =>
    Scaffold(drawer: drawer, body: const SizedBox());

void main() {
  group('CommonDrawer', () {
    testWidgets('logged out: shows title, items and sign in only', (
      tester,
    ) async {
      var itemTaps = 0;
      var signIns = 0;
      await tester.pumpAppL10n(
        _hostWithDrawer(
          CommonDrawer(
            title: 'Menu',
            items: [
              CommonDrawerItem(title: 'One', onTap: () => itemTaps++),
              CommonDrawerItem(title: 'Two', onTap: () {}),
            ],
            onSignIn: () => signIns++,
          ),
        ),
      );
      await _openDrawer(tester);
      expect(find.text('Menu'), findsOneWidget);
      expect(find.text('One'), findsOneWidget);
      expect(find.text('Two'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Logout'), findsNothing);
      expect(find.byType(ProfileCardWidget), findsNothing);

      await tester.tap(find.text('One'));
      await tester.pumpAndSettle();
      expect(itemTaps, 1);
      // drawer closes after tap
      expect(find.text('Menu'), findsNothing);

      await _openDrawer(tester);
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      expect(signIns, 1);
    });

    testWidgets('logged in: profile card + logout callback', (tester) async {
      var logouts = 0;
      var profileTaps = 0;
      await tester.pumpAppL10n(
        _hostWithDrawer(
          CommonDrawer(
            items: const [],
            isLoggedIn: true,
            profileUsername: 'john',
            profileEmail: 'j@d.com',
            onProfileTap: () => profileTaps++,
            onLogout: () => logouts++,
          ),
        ),
      );
      await _openDrawer(tester);
      expect(find.text('john'), findsOneWidget);
      expect(find.text('j@d.com'), findsOneWidget);
      expect(find.text('Logout'), findsOneWidget);
      expect(find.text('Sign In'), findsNothing);

      await tester.tap(find.text('john'));
      await tester.pumpAndSettle();
      expect(profileTaps, 1);

      await _openDrawer(tester);
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();
      expect(logouts, 1);
    });

    testWidgets('no footer without onLogout/onSignIn', (tester) async {
      await tester.pumpAppL10n(_hostWithDrawer(const CommonDrawer(items: [])));
      await _openDrawer(tester);
      expect(find.text('Sign In'), findsNothing);
      expect(find.byType(Divider), findsNothing);
    });

    testWidgets('close button pops the drawer', (tester) async {
      await tester.pumpAppL10n(
        _hostWithDrawer(const CommonDrawer(title: 'Menu', items: [])),
      );
      await _openDrawer(tester);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.text('Menu'), findsNothing);
    });
  });

  group('buildAppDrawer', () {
    late MockAnalyticsService analytics;

    setUp(() {
      analytics = MockAnalyticsService();
      when(() => analytics.logEvent(any())).thenAnswer((_) async {});
    });

    setUpAll(() {
      registerFallbackValue(
        AnalyticsEvent(category: 'c', action: 'a', name: 'n'),
      );
    });

    Future<void> pump(
      WidgetTester tester,
      ProfileState state, {
      bool loggedIn = false,
    }) async {
      final prefs = await makeFakePrefs({StorageKeys.authIsLoggedIn: loggedIn});
      await tester.pumpAppL10n(
        Consumer(
          builder: (context, ref, _) =>
              _hostWithDrawer(buildAppDrawer(context, ref)),
        ),
        overrides: [
          profileControllerProvider.overrideWith(
            () => _FakeProfileNotifier(state),
          ),
          preferenceManagerProvider.overrideWithValue(prefs),
          analyticsServiceProvider.overrideWithValue(analytics),
        ],
      );
      await _openDrawer(tester);
    }

    testWidgets('guest sees help, settings, sign in; hides login-only items', (
      tester,
    ) async {
      await pump(
        tester,
        ProfileState(
          profilePageItems: [
            ProfilePageItemModel(id: '1', title: 'Public'),
            ProfilePageItemModel(
              id: '2',
              title: 'Wishlist',
              action: ActionResponseModel(
                config: ConfigResponseModel()..requireLogin = true,
              ),
            ),
          ],
        ),
      );
      expect(find.text('help_support'), findsOneWidget);
      expect(find.text('Public'), findsOneWidget);
      expect(find.text('Wishlist'), findsNothing);
      expect(find.text('settings'), findsOneWidget);
      expect(find.text('profile_settings'), findsNothing);
      expect(find.text('sign_in'), findsOneWidget);
      expect(find.text('logout'), findsNothing);
    });

    testWidgets('logged in shows login-only items, profile settings, logout', (
      tester,
    ) async {
      await pump(
        tester,
        ProfileState(
          data: ProfileModel(
            username: 'uname',
            firstName: 'Jane',
            lastName: 'Roe',
            email: 'jane@x.com',
          ),
          profilePageItems: [
            ProfilePageItemModel(
              id: '2',
              title: 'Wishlist',
              action: ActionResponseModel(
                config: ConfigResponseModel()..requireLogin = true,
              ),
            ),
          ],
        ),
        loggedIn: true,
      );
      expect(find.text('Wishlist'), findsOneWidget);
      expect(find.text('profile_settings'), findsOneWidget);
      expect(find.text('logout'), findsOneWidget);
      expect(find.text('sign_in'), findsNothing);
      // no displayName -> full name used in the profile card
      expect(find.text('Jane Roe'), findsOneWidget);
      expect(find.text('jane@x.com'), findsOneWidget);
    });

    testWidgets('displayName wins; falls back to username', (tester) async {
      await pump(
        tester,
        ProfileState(
          data: ProfileModel(displayName: 'Disp', username: 'u', email: 'e'),
        ),
        loggedIn: true,
      );
      expect(find.text('Disp'), findsOneWidget);
    });

    testWidgets('username fallback when no names', (tester) async {
      await pump(
        tester,
        ProfileState(
          data: ProfileModel(username: 'onlyuser', email: 'e'),
        ),
        loggedIn: true,
      );
      expect(find.text('onlyuser'), findsOneWidget);
    });
  });
}
