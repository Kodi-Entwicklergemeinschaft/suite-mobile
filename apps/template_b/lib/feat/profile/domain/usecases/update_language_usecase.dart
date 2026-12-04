import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/profile/data/repositories/profile_repository_impl.dart';
import '../repositories/profile_repository.dart';
import '../../data/models/language_preference_model.dart';

class UpdateLanguageParams {
  final String language;
  const UpdateLanguageParams(this.language);
}

/// UseCase to persist the user's language preference
class UpdateLanguageUseCase
    implements BaseUseCase<LanguagePreferenceModel, UpdateLanguageParams> {
  final ProfileRepository repository;

  UpdateLanguageUseCase({required this.repository});

  @override
  Future<Either<Exception, LanguagePreferenceModel>> call(
    UpdateLanguageParams params,
  ) {
    return repository.updateLanguage(params.language);
  }
}

/// Provider for UpdateLanguageUseCase
final updateLanguageUseCaseProvider = Provider((ref) {
  return UpdateLanguageUseCase(
    repository: ref.watch(profileRepositoryProvider),
  );
});
