import 'package:common_components/common_components.dart';
import 'package:network/network.dart';

/// Response from casting/retracting a poll vote — same shape either way,
/// mirroring the listing's own `pollOptions` (each option's updated
/// `voteCount`/`votedByMe`).
///
/// [ListingDetailNotifier.vote]/[ListingDetailNotifier.retractVote] don't
/// actually read this back into the UI — they re-fetch the full listing
/// afterwards instead, so every option's percentage/highlight reflects the
/// same source of truth the rest of the screen uses. This model exists so
/// the vote/retract calls stay typed like every other endpoint in this app.
class VoteResponseModel extends BaseModel<VoteResponseModel> {
  final List<PollOptionModel>? pollOptions;

  VoteResponseModel({this.pollOptions});

  @override
  VoteResponseModel fromJson(Map<String, dynamic> json) {
    final dataMap = json['data'] as Map<String, dynamic>? ?? json;
    return VoteResponseModel(
      pollOptions: (dataMap['pollOptions'] as List<dynamic>?)
          ?.map((e) => PollOptionModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {'pollOptions': pollOptions?.map((e) => e.toJson()).toList()};
  }
}
