import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'linkhub_group_model.dart';
import 'linkhub_link_model.dart';

class LinkhubSearchState {
  final String query;
  final List<LinkhubLinkModel> filteredLinks;
  final List<LinkhubGroupModel> filteredGroups;

  const LinkhubSearchState({
    this.query = '',
    this.filteredLinks = const [],
    this.filteredGroups = const [],
  });

  bool get hasActiveSearch => query.isNotEmpty;
}

/// Scoped per screen instance (`.family`, keyed by an opaque per-instance
/// token) — mirrors `subServiceSearchProvider` so multiple pushed
/// `CommonLinkhubScreen`s (or the same one re-pushed) never share search state.
final linkhubSearchProvider = NotifierProvider.autoDispose
    .family<LinkhubSearchNotifier, LinkhubSearchState, Object>(
  (instanceKey) => LinkhubSearchNotifier(),
);

class LinkhubSearchNotifier extends Notifier<LinkhubSearchState> {
  List<LinkhubLinkModel> _allLinks = const [];
  List<LinkhubGroupModel> _allGroups = const [];

  @override
  LinkhubSearchState build() => const LinkhubSearchState();

  /// Call once from `initState` with the screen's full, already-loaded
  /// `links`/`groups` — linkhub has no dedicated list/search API, the whole
  /// set arrives up front embedded in the digital-townhall config response.
  void seed(
    List<LinkhubLinkModel> allLinks,
    List<LinkhubGroupModel> allGroups,
  ) {
    _allLinks = allLinks;
    _allGroups = allGroups;
    _apply(state.query);
  }

  void search(String rawQuery) => _apply(rawQuery);

  void _apply(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) {
      state = LinkhubSearchState(
        query: query,
        filteredLinks: _allLinks,
        filteredGroups: _allGroups,
      );
      return;
    }

    final filteredLinks =
        _allLinks.where((l) => l.title.toLowerCase().contains(query)).toList();

    final filteredGroups = <LinkhubGroupModel>[];
    for (final g in _allGroups) {
      final matches =
          g.links.where((l) => l.title.toLowerCase().contains(query)).toList();
      if (matches.isNotEmpty) {
        filteredGroups.add(
          LinkhubGroupModel(title: g.title, image: g.image, links: matches),
        );
      }
    }

    state = LinkhubSearchState(
      query: query,
      filteredLinks: filteredLinks,
      filteredGroups: filteredGroups,
    );
  }
}
