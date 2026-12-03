/// Parses the params `listing_detail`'s GoRoute builder needs in one place.
/// Reads the query string (in-app navigation, deep links) and falls back to
/// a `{'listingId': ...}` `extra` map (feature packages such as poi and
/// upload_listing, which cannot know this template's route shape).
class ListingDetailRouteParams {
  final String listingId;
  final String familyKey;
  final DateTime? referenceDate;

  const ListingDetailRouteParams({
    required this.listingId,
    this.familyKey = '',
    this.referenceDate,
  });

  factory ListingDetailRouteParams.fromQuery(Map<String, String> query) {
    return ListingDetailRouteParams(
      listingId: query['id'] ?? '',
      familyKey: query['familyKey'] ?? '',
      referenceDate: DateTime.tryParse(query['referenceDate'] ?? ''),
    );
  }

  factory ListingDetailRouteParams.fromRoute({
    required Map<String, String> query,
    Object? extra,
  }) {
    final params = ListingDetailRouteParams.fromQuery(query);
    if (params.listingId.isNotEmpty || extra is! Map) return params;
    final extraId = extra['listingId']?.toString() ?? '';
    return ListingDetailRouteParams(
      listingId: extraId,
      familyKey: params.familyKey,
      referenceDate: params.referenceDate,
    );
  }
}
