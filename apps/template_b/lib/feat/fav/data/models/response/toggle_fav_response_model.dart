import 'package:network/network.dart';

class ToggleFavResponseModel extends BaseModel<ToggleFavResponseModel> {
  final bool? success;
  final String? message;

  ToggleFavResponseModel({this.success, this.message});

  @override
  ToggleFavResponseModel fromJson(Map<String, dynamic> json) {
    return ToggleFavResponseModel(
      success: json['success'] as bool?,
      message: json['message'] as String?,
    );
  }

  @override
  Map<String, dynamic> toJson() => {'success': success, 'message': message};
}
