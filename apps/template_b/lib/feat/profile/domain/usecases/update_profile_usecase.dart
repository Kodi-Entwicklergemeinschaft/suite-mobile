import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/profile/data/repositories/profile_repository_impl.dart';
import '../repositories/profile_repository.dart';
import '../../data/models/profile_model.dart';
import '../../data/models/edit_profile_request_model.dart';

/// Parameters for UpdateProfileUseCase
class UpdateProfileParams {
  final EditProfileRequestModel request;
  UpdateProfileParams({required this.request});
}

/// UseCase to update the current user's profile
class UpdateProfileUseCase
    implements BaseUseCase<ProfileModel, UpdateProfileParams> {
  final ProfileRepository repository;

  UpdateProfileUseCase({required this.repository});

  @override
  Future<Either<Exception, ProfileModel>> call(UpdateProfileParams params) {
    return repository.updateProfile(params.request);
  }
}

/// Provider for UpdateProfileUseCase
final updateProfileUseCaseProvider = Provider((ref) {
  return UpdateProfileUseCase(repository: ref.watch(profileRepositoryProvider));
});
