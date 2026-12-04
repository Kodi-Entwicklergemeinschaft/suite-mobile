import 'package:mocktail/mocktail.dart';
import 'package:template_b/feat/profile/domain/repositories/profile_repository.dart';
import 'package:template_b/feat/profile/service/profile_service.dart';
import 'package:template_b/feat/auth/service/auth_service.dart';
import 'package:template_b/feat/auth/domain/usecases/logout_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_profile_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_profile_page_config_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_city_languages_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/get_language_preference_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/update_language_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/update_profile_usecase.dart';
import 'package:template_b/feat/profile/domain/usecases/delete_account_usecase.dart';

class MockProfileService extends Mock implements ProfileService {}

class MockAuthService extends Mock implements AuthService {}

class MockProfileRepository extends Mock implements ProfileRepository {}

class MockLogoutUseCase extends Mock implements LogoutUseCase {}

class MockGetProfileUseCase extends Mock implements GetProfileUseCase {}

class MockGetProfilePageConfigUseCase extends Mock
    implements GetProfilePageConfigUseCase {}

class MockGetCityLanguagesUseCase extends Mock
    implements GetCityLanguagesUseCase {}

class MockGetLanguagePreferenceUseCase extends Mock
    implements GetLanguagePreferenceUseCase {}

class MockUpdateLanguageUseCase extends Mock implements UpdateLanguageUseCase {}

class MockUpdateProfileUseCase extends Mock implements UpdateProfileUseCase {}

class MockDeleteAccountUseCase extends Mock implements DeleteAccountUseCase {}
