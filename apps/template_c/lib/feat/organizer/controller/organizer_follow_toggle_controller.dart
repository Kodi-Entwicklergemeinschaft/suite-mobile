import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_c/feat/organizer/controller/organizer_detail_controller.dart';
import 'package:template_c/feat/organizer/controller/organizer_list_controller.dart';
import 'package:template_c/feat/organizer/domain/usecases/toggle_organizer_follow_usecase.dart';
import 'package:template_c/feat/profile/controllers/profile_controller.dart';

final organizerSubscriptionsProvider =
    NotifierProvider<OrganizerSubscriptionsNotifier, Map<String, bool>>(
      () => OrganizerSubscriptionsNotifier(),
    );

class OrganizerSubscriptionsNotifier extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() => {};

  void updateSubscription(String id, bool isFollowing) {
    state = {...state, id: isFollowing};
  }

  void setSubscriptions(Map<String, bool> subs) {
    state = {...state, ...subs};
  }
}

final organizerToggleControllerProvider =
    Provider<OrganizerFollowToggleController>(
      (ref) => OrganizerFollowToggleController(ref),
    );

class OrganizerFollowToggleController {
  final Ref _ref;

  OrganizerFollowToggleController(this._ref);

  Future<void> toggle(String userId, {required bool subscribe}) async {
    final result = await _ref
        .read(toggleOrganizerFollowUseCaseProvider)
        .call(userId, subscribe: subscribe);

    result.fold(
      (_) {}, // API failed — leave UI unchanged
      (_) {
        // API succeeded — update locally for an instant UI response
        _ref
            .read(organizerSubscriptionsProvider.notifier)
            .updateSubscription(userId, subscribe);
        _ref
            .read(organizerListControllerProvider.notifier)
            .updateSubscription(userId, subscribe);

        final detailProvider = organizerDetailControllerProvider(userId);
        if (_ref.read(detailProvider.exists)) {
          _ref.read(detailProvider.notifier).updateSubscription(subscribe);
        }

        // Refresh profile to update counts
        if (_ref.read(profileControllerProvider.exists)) {
          _ref.read(profileControllerProvider.notifier).getProfile();
        }

        // Silently refetch the organizer list/recommendations so ordering
        // follows whatever the backend returns (e.g. subscribed organizers
        // at top), without flashing the full-list loading state.
        final listNotifier = _ref.read(
          organizerListControllerProvider.notifier,
        );
        listNotifier.refetchOrganizersSilently();
        // listNotifier.fetchRecommendations(silent: true);
      },
    );
  }
}
