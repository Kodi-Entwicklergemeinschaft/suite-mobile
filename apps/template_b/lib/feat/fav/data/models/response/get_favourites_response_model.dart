import 'package:network/network.dart';
import 'package:template_b/feat/listing/data/models/listing_model.dart';

class GetFavouritesResponseModel extends BaseModel<GetFavouritesResponseModel> {
  final bool? success;
  final String? message;
  final List<ListingModel>? items;
  final GetFavouritesMeta? meta;

  GetFavouritesResponseModel({
    this.success,
    this.message,
    this.items,
    this.meta,
  });

  @override
  GetFavouritesResponseModel fromJson(Map<String, dynamic> json) {
    final dataMap = json['data'] as Map<String, dynamic>? ?? {};
    return GetFavouritesResponseModel(
      success: json['success'] as bool?,
      message: json['message'] as String?,
      items: (dataMap['items'] as List<dynamic>?)
          ?.map((e) => ListingModel().fromJson(e as Map<String, dynamic>))
          .toList(),
      meta: dataMap['meta'] != null
          ? GetFavouritesMeta().fromJson(
              dataMap['meta'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'success': success,
    'message': message,
    'data': {
      'items': items?.map((e) => e.toJson()).toList(),
      'meta': meta?.toJson(),
    },
  };

  bool get hasNextPage => meta?.hasNextPage ?? false;
}

class GetFavouritesMeta extends BaseModel<GetFavouritesMeta> {
  final int? page;
  final int? limit;
  final int? total;
  final int? totalPages;
  final bool? hasNextPage;
  final bool? hasPreviousPage;

  GetFavouritesMeta({
    this.page,
    this.limit,
    this.total,
    this.totalPages,
    this.hasNextPage,
    this.hasPreviousPage,
  });

  @override
  GetFavouritesMeta fromJson(Map<String, dynamic> json) {
    return GetFavouritesMeta(
      page: json['page'] as int?,
      limit: json['limit'] as int?,
      total: json['total'] as int?,
      totalPages: json['totalPages'] as int?,
      hasNextPage: json['hasNextPage'] as bool?,
      hasPreviousPage: json['hasPreviousPage'] as bool?,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'page': page,
    'limit': limit,
    'total': total,
    'totalPages': totalPages,
    'hasNextPage': hasNextPage,
    'hasPreviousPage': hasPreviousPage,
  };
}
