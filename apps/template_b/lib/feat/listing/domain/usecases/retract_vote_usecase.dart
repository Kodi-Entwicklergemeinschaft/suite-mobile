import 'package:network/network.dart';
import '../repositories/listing_repository.dart';
import '../../data/models/vote_response_model.dart';

/// UseCase for retracting the current user's vote on a poll-type listing.
class RetractVoteUseCase implements BaseUseCase<VoteResponseModel, String> {
  final ListingRepository repository;

  RetractVoteUseCase({required this.repository});

  @override
  Future<Either<Exception, VoteResponseModel>> call(String listingId) {
    return repository.retractVote(listingId);
  }
}
