import 'package:network/network.dart';

/// The user who created a listing (API field `createdByUser`, nested inside
/// a listing response) — id/name/avatar plus follow-related flags.
class ListingCreatorModel extends BaseModel<ListingCreatorModel> {
  final String? id;
  final String? username;
  final String? displayName;
  final String? avatar;
  final bool? isOrganizer;
  final bool? isFollowing;

  ListingCreatorModel({
    this.id,
    this.username,
    this.displayName,
    this.avatar,
    this.isOrganizer,
    this.isFollowing,
  });

  String? get name =>
      (displayName?.isNotEmpty == true) ? displayName : username;

  @override
  ListingCreatorModel fromJson(Map<String, dynamic> json) {
    return ListingCreatorModel(
      id: json['id'] as String?,
      username: json['username'] as String?,
      displayName: json['displayName'] as String?,
      avatar: json['avatar'] as String?,
      isOrganizer: json['isOrganizer'] as bool?,
      isFollowing: json['isFollowing'] as bool?,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'displayName': displayName,
    'avatar': avatar,
    'isOrganizer': isOrganizer,
    'isFollowing': isFollowing,
  };
}
