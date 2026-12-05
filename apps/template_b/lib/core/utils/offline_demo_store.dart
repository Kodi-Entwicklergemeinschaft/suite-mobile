/// In-memory state for offline/demo mode (see [isLiveMode] in
/// `config_mode.dart`).
///
/// Without a backend, user actions such as adding a favourite or voting in a
/// poll would otherwise be forgotten immediately. This store keeps them for
/// the current app session so the demo screens behave consistently; nothing
/// is persisted.
class OfflineDemoStore {
  OfflineDemoStore._();

  /// Ids of listings the user marked as favourite.
  static final Set<String> favouriteListingIds = {};

  /// Poll votes: listing id → id of the option the user voted for.
  static final Map<String, String> pollVotes = {};

  /// Profile fields the user changed on the edit-profile screen. They are
  /// applied on top of the bundled `assets/config/profile.json`.
  static final Map<String, dynamic> profileChanges = {};
}
