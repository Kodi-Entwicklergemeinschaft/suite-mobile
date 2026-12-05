import 'package:network/network.dart';
import '../../data/models/listing_filter_model.dart';
import '../../data/models/listing_model.dart';
import '../../data/models/listing_response_model.dart';
import '../../data/models/vote_response_model.dart';

/// Abstract repository for listing operations
/// Note: tenantId is passed automatically via HeaderInterceptor from preferences
abstract class ListingRepository {
  /// Get paginated list of listings with filtering
  Future<Either<Exception, ListingResponseModel>> getListings(
    ListingFilterModel filter,
  );

  /// Get single listing by ID
  Future<Either<Exception, ListingModel>> getListingById(String listingId);

  /// Get single listing by slug
  Future<Either<Exception, ListingModel>> getListingBySlug(String slug);

  /// Cast (or switch) the current user's vote on a poll-type listing.
  Future<Either<Exception, VoteResponseModel>> castVote(
    String listingId,
    String optionId,
  );

  /// Retract the current user's vote on a poll-type listing. No-op
  /// server-side if the user hadn't voted.
  Future<Either<Exception, VoteResponseModel>> retractVote(String listingId);
}
