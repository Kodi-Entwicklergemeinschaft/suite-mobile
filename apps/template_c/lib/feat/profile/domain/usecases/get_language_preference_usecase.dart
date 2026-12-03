import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_c/feat/profile/data/repo_impl/profile_repo_impl.dart';
import '../repositories/profile_repository.dart';
import '../../data/models/language_preference_model.dart';

/// UseCase to fetch the user's persisted language preference
class GetLanguagePreferenceUseCase
    implements BaseUseCase<LanguagePreferenceModel, NoParams> {
  final ProfileRepository repository;

  GetLanguagePreferenceUseCase({required this.repository});

  @override
  Future<Either<Exception, LanguagePreferenceModel>> call(NoParams params) {
    return repository.getLanguagePreference();
  }
}

/// Provider for GetLanguagePreferenceUseCase
final getLanguagePreferenceUseCaseProvider = Provider((ref) {
  return GetLanguagePreferenceUseCase(
    repository: ref.watch(profileRepositoryProvider),
  );
});
