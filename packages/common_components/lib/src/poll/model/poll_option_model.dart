/// One option on a poll-type listing.
///
/// [id] is null for an option that only exists locally — not yet created on
/// the backend. The create/update listing payload uses this to distinguish
/// a brand new option (sent as `{title}`) from an edit of an existing one
/// (sent as `{id, title}`) — see [toJson].
///
/// [voteCount]/[votedByMe] are only ever populated when parsing
/// `GET /api/listings/:id` (or the listings list) — they're never sent back
/// on create/update.
class PollOptionModel {
  final String? id;
  final String title;
  final int? voteCount;
  final bool? votedByMe;

  const PollOptionModel({
    this.id,
    required this.title,
    this.voteCount,
    this.votedByMe,
  });

  factory PollOptionModel.fromJson(Map<String, dynamic> json) {
    return PollOptionModel(
      id: json['id']?.toString(),
      title: json['title']?.toString() ?? '',
      voteCount: json['voteCount'] as int?,
      votedByMe: json['votedByMe'] as bool?,
    );
  }

  /// `{id, title}` when [id] is set (an edit of an existing option),
  /// `{title}` otherwise (a brand new option) — correct for both the create
  /// payload (every option is new, so [id] is always null) and the update
  /// payload (a mix of both) without the caller needing to branch.
  Map<String, dynamic> toJson() {
    return {if (id != null) 'id': id, 'title': title};
  }

  PollOptionModel copyWith({String? title}) {
    return PollOptionModel(
      id: id,
      title: title ?? this.title,
      voteCount: voteCount,
      votedByMe: votedByMe,
    );
  }
}
