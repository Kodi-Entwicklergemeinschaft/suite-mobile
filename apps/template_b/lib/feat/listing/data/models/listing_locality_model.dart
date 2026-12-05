import 'package:network/network.dart';

/// One entry of a listing's `localities` array — a reference to a locality
/// by id (the API never inlines the resolved locality name here; that has
/// to be looked up separately via `GET /api/localities`).
class ListingLocalityModel extends BaseModel<ListingLocalityModel> {
  final String? localityId;
  final bool? isActive;

  ListingLocalityModel({this.localityId, this.isActive});

  @override
  ListingLocalityModel fromJson(Map<String, dynamic> json) {
    return ListingLocalityModel(
      localityId: json['localityId'] as String?,
      isActive: json['isActive'] as bool?,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'localityId': localityId,
    'isActive': isActive,
  };
}
