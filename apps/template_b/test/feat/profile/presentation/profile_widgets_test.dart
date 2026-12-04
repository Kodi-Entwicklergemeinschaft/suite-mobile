import 'package:common_components/common_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/profile/controller/profile_controller.dart';
import 'package:template_b/feat/profile/state/profile_state.dart';
import 'package:template_b/feat/profile/data/models/edit_profile_request_model.dart';
import 'package:template_b/feat/profile/data/models/profile_model.dart';
import 'package:template_b/feat/profile/data/models/profile_page_config_model.dart';
import 'package:template_b/feat/profile/domain/usecases/get_city_languages_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_language_preference_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_profile_page_config_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_profile_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/update_language_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/update_profile_usecase.dart';
import 'package:template_b/feat/auth/domain/usecases/logout_usecase.dart';
import 'package:template_b/feat/profile/presentation/screens/edit_profile_screen.dart';
import 'package:template_b/feat/profile/presentation/widgets/menu_item_widget.dart';
import 'package:template_b/feat/profile/presentation/widgets/profile_card_widget.dart';

import '../../../helpers/mocks.dart';
import '../../../helpers/profile_mocks.dart';
import '../../../helpers/profile_l10n.dart';
import '../../../helpers/profile_prefs.dart';
import '../../../helpers/pump_app.dart';

class _FakeProfileNotifier extends ProfileNotifier {
  _FakeProfileNotifier(this.initial);
  final ProfileState initial;
  @override
  ProfileState build() => initial;
}

void main() {
  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(
      UpdateProfileParams(request: EditProfileRequestModel()),
    );
  });

  group('MenuItemWidget', () {
    testWidgets('renders title and fires onTap', (tester) async {
      var taps = 0;
      await tester.pumpAppL10n(
        MenuItemWidget(
          title: 'Settings',
          onTap: () => taps++,
          trailing: const Icon(Icons.chevron_right),
        ),
      );
      expect(find.text('Settings'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
      await tester.tap(find.text('Settings'));
      expect(taps, 1);
    });

    testWidgets('renders leading widget', (tester) async {
      await tester.pumpAppL10n(
        MenuItemWidget(
          title: 'A',
          onTap: () {},
          leading: const Icon(Icons.star),
          trailing: const SizedBox(),
        ),
      );
      expect(find.byIcon(Icons.star), findsOneWidget);
    });
  });

  group('ProfileCardWidget', () {
    testWidgets('shows username/email and placeholder icon', (tester) async {
      var taps = 0;
      await tester.pumpAppL10n(
        ProfileCardWidget(
          onTap: () => taps++,
          username: 'john',
          email: 'j@d.com',
        ),
      );
      expect(find.text('john'), findsOneWidget);
      expect(find.text('j@d.com'), findsOneWidget);
      expect(find.byIcon(Icons.person), findsOneWidget);
      await tester.tap(find.text('john'));
      expect(taps, 1);
    });

    testWidgets('falls back to dashes when null', (tester) async {
      await tester.pumpApp(ProfileCardWidget(onTap: () {}));
      expect(find.text('-'), findsNWidgets(2));
    });
  });

  group('EditProfileScreen', () {
    late MockUpdateProfileUseCase update;

    Future<void> pump(WidgetTester tester, {ProfileModel? profile}) async {
      update = MockUpdateProfileUseCase();
      final getProfile = MockGetProfileUseCase();
      final pageConfig = MockGetProfilePageConfigUseCase();
      final analytics = MockAnalyticsService();
      when(() => analytics.logScreenView(any())).thenAnswer((_) async {});
      when(() => analytics.logScreenEnd(any())).thenAnswer((_) async {});
      when(() => getProfile.call(any())).thenAnswer(
        (_) async => Right(
          profile ??
              ProfileModel(
                id: 'u1',
                username: 'john',
                firstName: 'John',
                lastName: 'Doe',
                email: 'j@d.com',
              ),
        ),
      );
      when(
        () => pageConfig.call(any()),
      ).thenAnswer((_) async => Right(ProfilePageConfigModel()));
      // Failure path: the success path pops via GoRouter (not mounted here).
      when(
        () => update.call(any()),
      ).thenAnswer((_) async => Left(Exception('save_failed')));
      await tester.pumpAppL10n(
        const EditProfileScreen(),
        overrides: [
          profileControllerProvider.overrideWith(
            () => _FakeProfileNotifier(
              ProfileState(
                data:
                    profile ??
                    ProfileModel(
                      id: 'u1',
                      username: 'john',
                      firstName: 'John',
                      lastName: 'Doe',
                      email: 'j@d.com',
                    ),
              ),
            ),
          ),
          getProfileUseCaseProvider.overrideWithValue(getProfile),
          getProfilePageConfigUseCaseProvider.overrideWithValue(pageConfig),
          updateProfileUseCaseProvider.overrideWithValue(update),
          logoutUseCaseProvider.overrideWithValue(MockLogoutUseCase()),
          getCityLanguagesUseCaseProvider.overrideWithValue(
            MockGetCityLanguagesUseCase(),
          ),
          getLanguagePreferenceUseCaseProvider.overrideWithValue(
            MockGetLanguagePreferenceUseCase(),
          ),
          updateLanguageUseCaseProvider.overrideWithValue(
            MockUpdateLanguageUseCase(),
          ),
          analyticsServiceProvider.overrideWithValue(analytics),
          apiHelperProvider.overrideWithValue(MockApiHelper()),
        ],
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('prefills fields from profile state', (tester) async {
      await pump(tester);
      expect(find.text('john'), findsOneWidget);
      expect(find.text('John'), findsOneWidget);
      expect(find.text('Doe'), findsOneWidget);
      expect(find.text('j@d.com'), findsOneWidget);
    });

    testWidgets('empty first name blocks submit and shows validation', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.widgetWithText(TextFormField, 'John'), '');
      await tester.ensureVisible(find.byType(AppButton));
      await tester.tap(find.byType(AppButton));
      await tester.pump();
      verifyNever(() => update.call(any()));
      expect(find.byType(TextFormField), findsWidgets);
      // some validation error text is rendered under the invalid field
      final errors = tester
          .widgetList<TextField>(find.byType(TextField))
          .where((t) => t.decoration?.errorText != null);
      expect(errors, isNotEmpty);
    });

    testWidgets('valid form submits to update use case', (tester) async {
      await pump(tester);
      await tester.ensureVisible(find.byType(AppButton));
      await tester.tap(find.byType(AppButton));
      await tester.pump();
      final captured = verify(() => update.call(captureAny())).captured;
      expect(captured, hasLength(1));
      expect(
        (captured.single as UpdateProfileParams).request.firstName,
        'John',
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 10));
    });

    Future<void> submitWithWebsite(WidgetTester tester, String website) async {
      await pump(
        tester,
        profile: ProfileModel(
          id: 'u1',
          username: 'john',
          firstName: 'John',
          lastName: 'Doe',
          email: 'j@d.com',
          website: website,
        ),
      );
      await tester.ensureVisible(find.byType(AppButton));
      await tester.tap(find.byType(AppButton));
      await tester.pump();
    }

    const sentWebsites = {
      'example.com': 'https://example.com',
      ' www.müller.de ': 'https://www.müller.de',
      'HTTPS://example.com': 'HTTPS://example.com',
      '': '',
    };
    for (final entry in sentWebsites.entries) {
      testWidgets('sends website "${entry.key}" as "${entry.value}"', (
        tester,
      ) async {
        await submitWithWebsite(tester, entry.key);
        final captured = verify(() => update.call(captureAny())).captured;
        expect(
          (captured.single as UpdateProfileParams).request.website,
          entry.value,
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(seconds: 10));
      });
    }

    testWidgets('ftp website blocks submit', (tester) async {
      await submitWithWebsite(tester, 'ftp://example.com');
      verifyNever(() => update.call(any()));
    });
  });
}
