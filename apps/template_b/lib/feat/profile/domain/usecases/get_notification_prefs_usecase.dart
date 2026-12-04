import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/profile/data/repositories/profile_repository_impl.dart';
import '../repositories/profile_repository.dart';
import '../../data/models/notification_prefs_model.dart';

/// UseCase to fetch the current user's notification/newsletter preferences
class GetNotificationPrefsUseCase
    implements BaseUseCase<NotificationPrefsResponseModel, NoParams> {
  final ProfileRepository repository;

  GetNotificationPrefsUseCase({required this.repository});

  @override
  Future<Either<Exception, NotificationPrefsResponseModel>> call(
    NoParams params,
  ) {
    return repository.getNotificationPrefs();
  }
}

/// Provider for GetNotificationPrefsUseCase
final getNotificationPrefsUseCaseProvider = Provider((ref) {
  return GetNotificationPrefsUseCase(
    repository: ref.watch(profileRepositoryProvider),
  );
});
