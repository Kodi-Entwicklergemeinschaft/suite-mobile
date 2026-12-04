import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locale/localization_controller.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:preference_manager/secure_preferences.dart';
import 'package:preference_manager/shared_pref.dart';
import 'package:template_b/core/constants/storage_keys.dart';
import 'package:template_b/feat/auth/data/models/request_model/guest_auth_request_model.dart';
import 'package:template_b/feat/auth/data/models/respnse_model/guest_auth_response_model.dart';
import 'package:template_b/feat/auth/domain/usecases/guest_auth_usecase.dart';
import 'package:template_b/feat/auth/service/auth_service.dart';
import 'package:template_b/feat/profile/data/models/language_preference_model.dart';
import 'package:template_b/feat/profile/domain/usecases/get_language_preference_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/update_language_usecase.dart';
import 'package:template_b/feat/splash/controllers/splash_controller.dart';
import 'package:template_b/feat/splash/state/splash_state.dart';
import 'package:template_b/theme_config/domain/usecases/get_theme_config_usecase.dart';
import 'package:theme/theme.dart';

import '../../../helpers/profile_mocks.dart';
import '../../../helpers/profile_prefs.dart';
import '../../../helpers/provider_container.dart';

class _MockTheme extends Mock implements GetThemeConfigUseCase {}

class _MockGuest extends Mock implements GuestAuthUseCase {}

class _MockSecure extends Mock implements SecurePreferences {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _MockTheme theme;
  late _MockGuest guest;
  late _MockSecure secure;
  late MockAuthService auth;
  late MockGetLanguagePreferenceUseCase langPref;
  late MockUpdateLanguageUseCase updateLang;

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(GuestAuthRequestModel(deviceId: 'd'));
    registerFallbackValue(const UpdateLanguageParams('en'));
  });

  setUp(() {
    theme = _MockTheme();
    guest = _MockGuest();
    secure = _MockSecure();
    auth = MockAuthService();
    langPref = MockGetLanguagePreferenceUseCase();
    updateLang = MockUpdateLanguageUseCase();
    when(
      () => theme.call(any()),
    ).thenAnswer((_) async => const Right(AppTheme.defaultTheme));
    when(() => secure.getString(any())).thenAnswer((_) async => null);
    when(
      () => auth.saveTokens(
        accessToken: any(named: 'accessToken'),
        refreshToken: any(named: 'refreshToken'),
        expiresIn: any(named: 'expiresIn'),
        role: any(named: 'role'),
        userId: any(named: 'userId'),
        isGuest: any(named: 'isGuest'),
      ),
    ).thenAnswer((_) async {});
    when(() => guest.call(any())).thenAnswer(
      (_) async => Right(
        GuestAuthResponseModel(
          id: 'g1',
          accessToken: 'tok',
          refreshToken: 'ref',
          expiresIn: 100,
        ),
      ),
    );
  });

  Future<ProviderContainer> build([
    Map<String, Object> prefValues = const {},
  ]) async {
    final prefs = await makeFakePrefs({
      StorageKeys.deviceId: 'dev-1',
      ...prefValues,
    });
    final c = makeContainer(
      overrides: [
        getThemeConfigUseCaseProvider.overrideWithValue(theme),
        guestAuthUseCaseProvider.overrideWithValue(guest),
        getLanguagePreferenceUseCaseProvider.overrideWithValue(langPref),
        updateLanguageUseCaseProvider.overrideWithValue(updateLang),
        preferenceManagerProvider.overrideWithValue(prefs),
        securePreferencesProvider.overrideWithValue(secure),
        authServiceProvider.overrideWithValue(auth),
      ],
    );
    c.listen(splashControllerProvider, (_, _) {});
    return c;
  }

  test('SplashState defaults / copyWith / hasError', () {
    const s = SplashState();
    expect(s.isLoading, true);
    expect(s.isSuccess, false);
    expect(s.hasError, false);
    expect(s.destination, SplashDestination.bottomNavigation);
    final c = s.copyWith(error: 'e', destination: SplashDestination.onboarding);
    expect(c.hasError, true);
    expect(c.destination, SplashDestination.onboarding);
  });

  test('initial state is loading', () async {
    final c = await build();
    expect(c.read(splashControllerProvider).isLoading, true);
  });

  test(
    'success: sets theme, authenticates guest, goes to bottom nav',
    () async {
      final c = await build();
      await c.read(splashControllerProvider.notifier).initializeApp();
      final s = c.read(splashControllerProvider);
      expect(s.isSuccess, true);
      expect(s.isLoading, false);
      expect(s.hasError, false);
      expect(s.destination, SplashDestination.bottomNavigation);
      expect(c.read(appThemeNotifierProvider), isNotNull);
      verify(
        () => auth.saveTokens(
          accessToken: 'tok',
          refreshToken: 'ref',
          expiresIn: 100,
          role: null,
          userId: null,
          isGuest: true,
        ),
      ).called(1);
    },
  );

  test('onboarding destination when enabled and not completed', () async {
    when(() => theme.call(any())).thenAnswer(
      (_) async => Right(
        AppTheme(
          colors: AppTheme.defaultTheme.colors,
          font: AppTheme.defaultTheme.font,
          onboardingEnabled: true,
        ),
      ),
    );
    final c = await build();
    await c.read(splashControllerProvider.notifier).initializeApp();
    expect(
      c.read(splashControllerProvider).destination,
      SplashDestination.onboarding,
    );
  });

  test('already completed onboarding skips it', () async {
    when(() => theme.call(any())).thenAnswer(
      (_) async => Right(
        AppTheme(
          colors: AppTheme.defaultTheme.colors,
          font: AppTheme.defaultTheme.font,
          onboardingEnabled: true,
        ),
      ),
    );
    final c = await build({StorageKeys.onboardingCompleted: true});
    await c.read(splashControllerProvider.notifier).initializeApp();
    expect(
      c.read(splashControllerProvider).destination,
      SplashDestination.bottomNavigation,
    );
  });

  test('theme config failure -> success with error message', () async {
    when(
      () => theme.call(any()),
    ).thenAnswer((_) async => Left(Exception('no theme')));
    final c = await build();
    await c.read(splashControllerProvider.notifier).initializeApp();
    final s = c.read(splashControllerProvider);
    expect(s.isSuccess, true);
    expect(s.isLoading, false);
    expect(s.error, contains('Failed to initialize'));
    verifyNever(() => guest.call(any()));
  });

  test('existing access token skips guest auth', () async {
    when(() => secure.getString(any())).thenAnswer((_) async => 'existing');
    final c = await build();
    await c.read(splashControllerProvider.notifier).initializeApp();
    verifyNever(() => guest.call(any()));
    expect(c.read(splashControllerProvider).isSuccess, true);
  });

  test('guest auth uses stored device id', () async {
    final c = await build();
    await c.read(splashControllerProvider.notifier).initializeApp();
    final req =
        verify(() => guest.call(captureAny())).captured.single
            as GuestAuthRequestModel;
    expect(req.deviceId, 'dev-1');
  });

  test('guest auth failure does not block splash', () async {
    when(() => guest.call(any())).thenAnswer((_) async => Left(Exception('x')));
    final c = await build();
    await c.read(splashControllerProvider.notifier).initializeApp();
    verifyNever(
      () => auth.saveTokens(
        accessToken: any(named: 'accessToken'),
        refreshToken: any(named: 'refreshToken'),
        expiresIn: any(named: 'expiresIn'),
        role: any(named: 'role'),
        userId: any(named: 'userId'),
        isGuest: any(named: 'isGuest'),
      ),
    );
    final s = c.read(splashControllerProvider);
    expect(s.isSuccess, true);
    expect(s.hasError, false);
  });

  test('guest response without token saves nothing', () async {
    when(
      () => guest.call(any()),
    ).thenAnswer((_) async => Right(GuestAuthResponseModel(id: 'g')));
    final c = await build();
    await c.read(splashControllerProvider.notifier).initializeApp();
    verifyNever(
      () => auth.saveTokens(
        accessToken: any(named: 'accessToken'),
        refreshToken: any(named: 'refreshToken'),
        expiresIn: any(named: 'expiresIn'),
        role: any(named: 'role'),
        userId: any(named: 'userId'),
        isGuest: any(named: 'isGuest'),
      ),
    );
  });

  test('language preference not fetched for guests', () async {
    final c = await build();
    await c.read(splashControllerProvider.notifier).initializeApp();
    await Future<void>.delayed(Duration.zero);
    verifyNever(() => langPref.call(any()));
  });

  test(
    'logged-in user with no saved language seeds backend with device lang',
    () async {
      when(() => langPref.call(any())).thenAnswer(
        (_) async => Right(LanguagePreferenceModel(statusCode: '200')),
      );
      when(() => updateLang.call(any())).thenAnswer(
        (_) async => Right(LanguagePreferenceModel(statusCode: '200')),
      );
      final c = await build({StorageKeys.authIsLoggedIn: true});
      await c.read(splashControllerProvider.notifier).initializeApp();
      await Future<void>.delayed(Duration.zero);
      final current = c.read(localizationControllerProvider).languageCode;
      final p =
          verify(() => updateLang.call(captureAny())).captured.single
              as UpdateLanguageParams;
      expect(p.language, current);
    },
  );

  test(
    'logged-in user whose preference equals current locale is left alone',
    () async {
      final c = await build({StorageKeys.authIsLoggedIn: true});
      final current = c.read(localizationControllerProvider).languageCode;
      when(() => langPref.call(any())).thenAnswer(
        (_) async => Right(LanguagePreferenceModel(preferredLanguage: current)),
      );
      await c.read(splashControllerProvider.notifier).initializeApp();
      await Future<void>.delayed(Duration.zero);
      verifyNever(() => updateLang.call(any()));
      expect(c.read(localizationControllerProvider).languageCode, current);
    },
  );
}
