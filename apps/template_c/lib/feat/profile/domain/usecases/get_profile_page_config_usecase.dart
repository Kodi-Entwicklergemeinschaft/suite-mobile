import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_c/feat/profile/data/models/profile_page_config_model.dart';
import 'package:template_c/feat/profile/data/repo_impl/profile_repo_impl.dart';
import 'package:template_c/feat/profile/domain/repositories/profile_repository.dart';

/// UseCase to fetch config-driven action items shown below Settings
/// on the profile page
class GetProfilePageConfigUseCase
    implements BaseUseCase<ProfilePageConfigModel, NoParams> {
  final ProfileRepository repository;

  GetProfilePageConfigUseCase({required this.repository});

  @override
  Future<Either<Exception, ProfilePageConfigModel>> call(NoParams params) {
    return repository.getProfilePageConfig();
  }
}

/// Provider for GetProfilePageConfigUseCase
final getProfilePageConfigUseCaseProvider = Provider((ref) {
  return GetProfilePageConfigUseCase(
    repository: ref.watch(profileRepositoryProvider),
  );
});
