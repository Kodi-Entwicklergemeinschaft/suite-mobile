import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

/// Scoped per screen instance (`.family`, keyed by an opaque per-instance
/// token) — `SubServiceScreen` is not a singleton: it's both a kept-alive
/// bottom-nav tab body AND independently pushable via `ServiceHubHandler`
/// when a service hub's children include another service hub, so multiple
/// instances with different `services` lists can be mounted concurrently.
final subServiceSearchProvider = NotifierProvider.autoDispose
    .family<SubServiceSearchNotifier, List<ServiceResponseModel>, Object>(
      (instanceKey) => SubServiceSearchNotifier(),
    );

class SubServiceSearchNotifier extends Notifier<List<ServiceResponseModel>> {
  List<ServiceResponseModel> _allServices = const [];
  String _query = '';

  @override
  List<ServiceResponseModel> build() => const [];

  /// Call from `initState` and from `didUpdateWidget` when
  /// `widget.params.services` changes — re-applies the *current* search
  /// query against the new list, matching prior behavior exactly.
  void seed(List<ServiceResponseModel> allServices) {
    _allServices = allServices;
    _apply();
  }

  void search(String query) {
    _query = query;
    _apply();
  }

  void _apply() {
    state = _query.isEmpty
        ? _allServices
        : _matchingServices(_allServices, _query.toLowerCase());
  }

  // Matching recurses into nested service_hub children (e.g. "Mobility") so
  // a search surfaces their tiles directly, flattened, without opening the hub.
  List<ServiceResponseModel> _matchingServices(
    List<ServiceResponseModel> services,
    String query,
  ) {
    final matches = <ServiceResponseModel>[];
    for (final service in services) {
      if ((service.label ?? '').toLowerCase().contains(query)) {
        matches.add(service);
      }
      final children = service.action?.config?.children;
      if (children != null && children.isNotEmpty) {
        matches.addAll(_matchingServices(children, query));
      }
    }
    return matches;
  }
}
