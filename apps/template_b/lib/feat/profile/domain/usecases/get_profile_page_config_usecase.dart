import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/profile/data/repositories/profile_repository_impl.dart';
import '../repositories/profile_repository.dart';
import '../../data/models/profile_page_config_model.dart';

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
