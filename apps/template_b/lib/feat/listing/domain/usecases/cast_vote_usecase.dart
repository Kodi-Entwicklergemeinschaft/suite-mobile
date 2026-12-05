import 'package:network/network.dart';
import '../repositories/listing_repository.dart';
import '../../data/models/vote_response_model.dart';

/// Params for CastVoteUseCase
class CastVoteParams {
  final String listingId;
  final String optionId;

  CastVoteParams({required this.listingId, required this.optionId});
}

/// UseCase for casting (or switching) the current user's vote on a
/// poll-type listing.
class CastVoteUseCase
    implements BaseUseCase<VoteResponseModel, CastVoteParams> {
  final ListingRepository repository;

  CastVoteUseCase({required this.repository});

  @override
  Future<Either<Exception, VoteResponseModel>> call(CastVoteParams params) {
    return repository.castVote(params.listingId, params.optionId);
  }
}
