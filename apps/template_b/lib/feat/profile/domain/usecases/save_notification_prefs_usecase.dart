import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/feat/profile/data/repositories/profile_repository_impl.dart';
import '../repositories/profile_repository.dart';
import '../../data/models/notification_prefs_model.dart';

class SaveNotificationPrefsParams {
  // Nullable so a caller updating one field (e.g. the push toggle) can omit
  // the other (newsletter) entirely — the two are independent tenant
  // preferences that happen to share this one PATCH endpoint. Resending a
  // stale value for the untouched field risks a spurious backend rejection,
  // e.g. newsletterSubscribed: true with no newsletterEmail on file when the
  // user only meant to flip notificationsEnabled.
  final bool? notificationsEnabled;
  final bool? newsletterSubscribed;
  final String? newsletterEmail;

  const SaveNotificationPrefsParams({
    this.notificationsEnabled,
    this.newsletterSubscribed,
    this.newsletterEmail,
  });
}

/// UseCase to save the current user's notification/newsletter preferences
class SaveNotificationPrefsUseCase
    implements
        BaseUseCase<
          NotificationPrefsResponseModel,
          SaveNotificationPrefsParams
        > {
  final ProfileRepository repository;

  SaveNotificationPrefsUseCase({required this.repository});

  @override
  Future<Either<Exception, NotificationPrefsResponseModel>> call(
    SaveNotificationPrefsParams params,
  ) {
    return repository.saveNotificationPrefs(
      notificationsEnabled: params.notificationsEnabled,
      newsletterSubscribed: params.newsletterSubscribed,
      newsletterEmail: params.newsletterEmail,
    );
  }
}

/// Provider for SaveNotificationPrefsUseCase
final saveNotificationPrefsUseCaseProvider = Provider((ref) {
  return SaveNotificationPrefsUseCase(
    repository: ref.watch(profileRepositoryProvider),
  );
});
