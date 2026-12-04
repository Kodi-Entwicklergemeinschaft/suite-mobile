import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:preference_manager/shared_pref.dart';

/// Local cache key for the user's push-notification choice.
const String notificationPrefsCacheKey = 'notifications_enabled';

/// Default `onPushNotificationChanged` behaviour of [OnboardingScreen] when
/// the host app doesn't supply its own.
///
/// This open-source build ships without a push-notification backend, so the
/// choice is only stored on the device. Host apps that sync the preference
/// to a server pass their own `onPushNotificationChanged` callback.
Future<void> persistPushNotificationPreference(
  WidgetRef ref,
  bool accepted,
) async {
  await ref
      .read(preferenceManagerProvider)
      .saveBool(notificationPrefsCacheKey, accepted);
}
