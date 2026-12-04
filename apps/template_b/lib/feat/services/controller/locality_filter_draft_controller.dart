import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/feat/home/controller/home_controller.dart';

/// Draft selection for [LocalityFilterScreen], seeded from `homeProvider`'s
/// current `selectedLocalityIds` on first read. Edits here stay local until
/// the screen explicitly commits them back into `homeProvider` (Apply) —
/// this must not be folded into `HomeState` directly, or every checkbox tap
/// would leak into the global Home screen state before Apply is pressed.
final localityFilterDraftProvider =
    NotifierProvider.autoDispose<LocalityFilterDraftNotifier, Set<String>>(
      () => LocalityFilterDraftNotifier(),
    );

class LocalityFilterDraftNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() =>
      Set<String>.from(ref.read(homeProvider).selectedLocalityIds);

  /// Toggles [id] in the draft, respecting the [max]-selection cap (single
  /// select when `max == 1`). Returns false without changing state when the
  /// cap is already reached, so the caller can show the max-selection error.
  bool toggle(String id, int max) {
    final updated = Set<String>.from(state);
    if (updated.contains(id)) {
      updated.remove(id);
    } else if (max == 1) {
      updated
        ..clear()
        ..add(id);
    } else if (updated.length < max) {
      updated.add(id);
    } else {
      return false;
    }
    state = updated;
    return true;
  }

  void reset() => state = {};
}
