import 'package:network/network.dart';
import 'package:template_b/feat/sub_service/model/response/service_response_model.dart';

/// Config-driven action items shown below Settings on the profile page
/// (e.g. Wishlist) — empty/missing items list means nothing is rendered.
class ProfilePageConfigModel extends BaseModel<ProfilePageConfigModel> {
  final bool? success;
  final String? message;
  final List<ProfilePageItemModel>? items;

  ProfilePageConfigModel({this.success, this.message, this.items});

  @override
  ProfilePageConfigModel fromJson(Map<String, dynamic> json) {
    final dataMap = json['data'] as Map<String, dynamic>? ?? {};
    return ProfilePageConfigModel(
      success: json['success'] as bool?,
      message: json['message'] as String?,
      items: (dataMap['items'] as List<dynamic>?)
          ?.map(
            (e) => ProfilePageItemModel().fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'success': success,
    'message': message,
    'data': {'items': items?.map((e) => e.toJson()).toList()},
  };
}

class ProfilePageItemModel extends BaseModel<ProfilePageItemModel> {
  final String? id;
  final String? slug;
  final String? title;
  final String? icon;
  final ActionResponseModel? action;

  ProfilePageItemModel({
    this.id,
    this.slug,
    this.title,
    this.icon,
    this.action,
  });

  @override
  ProfilePageItemModel fromJson(Map<String, dynamic> json) {
    return ProfilePageItemModel(
      id: json['id'] as String?,
      slug: json['slug'] as String?,
      title: json['title'] as String?,
      icon: json['icon'] as String?,
      action: json['actionConfig'] != null
          ? ActionResponseModel().fromJson(
              json['actionConfig'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'slug': slug,
    'title': title,
    'icon': icon,
    'actionConfig': action?.toJson(),
  };
}
