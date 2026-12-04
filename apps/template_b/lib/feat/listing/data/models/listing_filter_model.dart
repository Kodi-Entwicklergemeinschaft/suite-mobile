import 'enums/moderation_status.dart';
import 'enums/visibility.dart';
import 'enums/source_type.dart';
import 'enums/sort_order.dart';
import 'enums/sort_by.dart';

/// Model for listing API filter/query parameters
class ListingFilterModel {
  final String? search;
  final String? categorySlug;
  final List<String>? categorySlugs;
  final String? subcategorySlug;
  final List<String>? subcategorySlugs;
  final ModerationStatus? moderationStatus;
  final Visibility? visibility;
  final SourceType? sourceType;
  final String? tagId;
  final bool? isFeatured;
  final String? createdByUserId;
  final DateTime? eventStartFrom;
  final DateTime? eventStartTo;
  final double? latitude;
  final double? longitude;
  final int? radiusMeters;
  final int? page;
  final int? limit;
  final SortBy? sortBy;
  final SortOrder? sortOrder;
  final bool? eventSort;
  final bool? isSearch;
  // Selected option keys per filter group, keyed by the group's own `key`
  // (e.g. `localityCodes`) — each group is sent as its own query param, with
  // multiple selected options within a group comma-joined
  // (e.g. `?localityCodes=old-town,musterstadt`).
  final Map<String, List<String>>? groupFilters;
  // Flat query params merged verbatim into the request (e.g. a filter
  // option's `queryParams: {"favoritesOnly": "true"}`).
  final Map<String, String>? extraQueryParams;

  ListingFilterModel({
    this.search,
    this.categorySlug,
    this.categorySlugs,
    this.subcategorySlug,
    this.subcategorySlugs,
    this.moderationStatus,
    this.visibility,
    this.sourceType,
    this.tagId,
    this.isFeatured,
    this.createdByUserId,
    this.eventStartFrom,
    this.eventStartTo,
    this.latitude,
    this.longitude,
    this.radiusMeters,
    this.page = 1,
    this.limit = 20,
    this.sortBy,
    this.sortOrder,
    this.eventSort,
    this.isSearch,
    this.groupFilters,
    this.extraQueryParams,
  });

  /// Convert filter to query parameters map
  Map<String, dynamic> toQueryParams() {
    final params = <String, dynamic>{};

    if (search != null && search!.isNotEmpty) params['search'] = search;
    if (categorySlug != null && categorySlug!.isNotEmpty)
      params['categorySlug'] = categorySlug;
    if (categorySlugs != null && categorySlugs!.isNotEmpty)
      params['categorySlugs'] = categorySlugs;
    if (subcategorySlug != null && subcategorySlug!.isNotEmpty)
      params['subcategorySlug'] = subcategorySlug;
    if (subcategorySlugs != null && subcategorySlugs!.isNotEmpty)
      params['subcategorySlugs'] = subcategorySlugs!.join(',');
    if (moderationStatus != null)
      params['moderationStatus'] = moderationStatus!.toApiValue();
    if (visibility != null) params['visibility'] = visibility!.toApiValue();
    if (sourceType != null) params['sourceType'] = sourceType!.toApiValue();
    if (tagId != null && tagId!.isNotEmpty) params['tagId'] = tagId;
    if (isFeatured != null) params['isFeatured'] = isFeatured;
    if (createdByUserId != null && createdByUserId!.isNotEmpty)
      params['createdByUserId'] = createdByUserId;
    if (eventStartFrom != null)
      params['eventStartFrom'] = eventStartFrom!.toUtc().toIso8601String();
    if (eventStartTo != null)
      params['eventStartTo'] = eventStartTo!.toUtc().toIso8601String();
    if (latitude != null) params['latitude'] = latitude;
    if (longitude != null) params['longitude'] = longitude;
    if (radiusMeters != null) params['radiusMeters'] = radiusMeters;
    if (page != null) params['page'] = page;
    if (limit != null) params['limit'] = limit;
    if (sortBy != null) params['sortBy'] = sortBy!.toApiValue();
    if (eventSort != null) params['eventSort'] = eventSort;
    if (sortOrder != null) params['sortOrder'] = sortOrder!.toApiValue();
    if (isSearch != null) params['searchEnable'] = isSearch;
    groupFilters?.forEach((groupKey, optionKeys) {
      if (groupKey.isEmpty || optionKeys.isEmpty) return;
      // An "All"-style option (backend key `-`) means "no filtering on this
      // group" — sent as an empty-value param rather than the literal `-`.
      params[groupKey] = optionKeys.contains('-') ? '' : optionKeys.join(',');
    });
    extraQueryParams?.forEach((key, value) => params[key] = value);

    return params;
  }

  ListingFilterModel copyWith({
    String? search,
    bool clearSearch = false,
    String? categorySlug,
    List<String>? categorySlugs,
    String? subcategorySlug,
    List<String>? subcategorySlugs,
    ModerationStatus? moderationStatus,
    Visibility? visibility,
    SourceType? sourceType,
    String? tagId,
    bool? isFeatured,
    String? createdByUserId,
    DateTime? eventStartFrom,
    DateTime? eventStartTo,
    bool clearEventDates = false,
    double? latitude,
    double? longitude,
    int? radiusMeters,
    int? page,
    int? limit,
    SortBy? sortBy,
    SortOrder? sortOrder,
    bool? eventSort,
    bool? isSearch,
    Map<String, List<String>>? groupFilters,
    bool clearGroupFilters = false,
    Map<String, String>? extraQueryParams,
    bool clearExtraQueryParams = false,
  }) {
    return ListingFilterModel(
      search: clearSearch ? null : (search ?? this.search),
      categorySlug: categorySlug ?? this.categorySlug,
      categorySlugs: categorySlugs ?? this.categorySlugs,
      subcategorySlug: subcategorySlug ?? this.subcategorySlug,
      subcategorySlugs: subcategorySlugs ?? this.subcategorySlugs,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      visibility: visibility ?? this.visibility,
      sourceType: sourceType ?? this.sourceType,
      tagId: tagId ?? this.tagId,
      isFeatured: isFeatured ?? this.isFeatured,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      eventStartFrom: clearEventDates
          ? null
          : (eventStartFrom ?? this.eventStartFrom),
      eventStartTo: clearEventDates
          ? null
          : (eventStartTo ?? this.eventStartTo),
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      page: page ?? this.page,
      limit: limit ?? this.limit,
      sortBy: sortBy ?? this.sortBy,
      sortOrder: sortOrder ?? this.sortOrder,
      eventSort: eventSort ?? this.eventSort,
      isSearch: isSearch ?? this.isSearch,
      groupFilters: clearGroupFilters
          ? null
          : (groupFilters ?? this.groupFilters),
      extraQueryParams: clearExtraQueryParams
          ? null
          : (extraQueryParams ?? this.extraQueryParams),
    );
  }
}
