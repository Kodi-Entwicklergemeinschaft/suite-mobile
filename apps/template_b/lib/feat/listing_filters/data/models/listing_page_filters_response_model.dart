import 'package:network/network.dart';

class ListingFilterOptionModel {
  final String? key;
  final String? label;
  // Extra query params merged into the request when this option is selected.
  final Map<String, String>? queryParams;
  // Requires login to select; guests see the shared sign-in prompt.
  final bool? requireLogin;
  // Feature flag this option depends on. Backend omits the option when
  // disabled, so no client-side gating is needed.
  final String? requireFeature;

  const ListingFilterOptionModel({
    this.key,
    this.label,
    this.queryParams,
    this.requireLogin,
    this.requireFeature,
  });

  factory ListingFilterOptionModel.fromJson(Map<String, dynamic> json) {
    final rawQueryParams = json['queryParams'] as Map<String, dynamic>?;
    return ListingFilterOptionModel(
      key: json['key'] as String?,
      label: json['label'] as String?,
      queryParams: rawQueryParams?.map(
        (key, value) => MapEntry(key, value.toString()),
      ),
      requireLogin: json['requireLogin'] as bool?,
      requireFeature: json['requireFeature'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'key': key,
    'label': label,
    if (queryParams != null) 'queryParams': queryParams,
    if (requireLogin != null) 'requireLogin': requireLogin,
    if (requireFeature != null) 'requireFeature': requireFeature,
  };
}

class ListingFilterGroupModel {
  final String? type;
  final String? key;
  final String? label;
  final List<ListingFilterOptionModel> options;

  const ListingFilterGroupModel({
    this.type,
    this.key,
    this.label,
    this.options = const [],
  });

  factory ListingFilterGroupModel.fromJson(Map<String, dynamic> json) {
    return ListingFilterGroupModel(
      type: json['type'] as String?,
      key: json['key'] as String?,
      label: json['label'] as String?,
      options: (json['options'] as List<dynamic>? ?? [])
          .map(
            (e) => ListingFilterOptionModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type,
    'key': key,
    'label': label,
    'options': options.map((e) => e.toJson()).toList(),
  };
}

/// Response model for `GET /api/app-config/listing-page-filters`.
///
/// The backend wraps the payload in the standard app-config envelope:
/// `{success, data: {filters: [...]}, message, timestamp, path, statusCode}`.
class ListingPageFiltersResponseModel
    implements BaseModel<ListingPageFiltersResponseModel> {
  final List<ListingFilterGroupModel> filters;

  ListingPageFiltersResponseModel({this.filters = const []});

  @override
  ListingPageFiltersResponseModel fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    return ListingPageFiltersResponseModel(
      filters: (data['filters'] as List<dynamic>? ?? [])
          .map(
            (e) => ListingFilterGroupModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'filters': filters.map((e) => e.toJson()).toList(),
  };
}
