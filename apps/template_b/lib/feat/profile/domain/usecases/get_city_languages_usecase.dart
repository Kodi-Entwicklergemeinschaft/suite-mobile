import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/profile/data/repositories/profile_repository_impl.dart';
import '../repositories/profile_repository.dart';
import '../../data/models/city_languages_model.dart';

/// UseCase to fetch languages enabled for the user's city
class GetCityLanguagesUseCase
    implements BaseUseCase<CityLanguagesModel, NoParams> {
  final ProfileRepository repository;

  GetCityLanguagesUseCase({required this.repository});

  @override
  Future<Either<Exception, CityLanguagesModel>> call(NoParams params) {
    return repository.getCityLanguages();
  }
}

/// Provider for GetCityLanguagesUseCase
final getCityLanguagesUseCaseProvider = Provider((ref) {
  return GetCityLanguagesUseCase(
    repository: ref.watch(profileRepositoryProvider),
  );
});
