import 'package:network/network.dart';

/// Languages enabled for the user's city
class CityLanguagesModel extends BaseModel<CityLanguagesModel> {
  final String? defaultLanguage;
  final List<String> enabledLanguages;
  final bool? success;
  final String? message;
  final String? statusCode;

  CityLanguagesModel({
    this.defaultLanguage,
    this.enabledLanguages = const [],
    this.success,
    this.message,
    this.statusCode,
  });

  @override
  CityLanguagesModel fromJson(Map<String, dynamic> json) {
    final dataMap = json['data'] as Map<String, dynamic>? ?? json;

    return CityLanguagesModel(
      defaultLanguage: dataMap['defaultLanguage'] as String?,
      enabledLanguages:
          (dataMap['enabledLanguages'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      success: json['success'] as bool?,
      message: json['message'] as String?,
      statusCode: json['statusCode']?.toString(),
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'data': {
        'defaultLanguage': defaultLanguage,
        'enabledLanguages': enabledLanguages,
      },
      'success': success,
      'message': message,
      'statusCode': statusCode,
    };
  }
}
