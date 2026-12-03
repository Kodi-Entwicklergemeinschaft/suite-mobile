import 'package:network/network.dart';

/// User's persisted language preference
class LanguagePreferenceModel extends BaseModel<LanguagePreferenceModel> {
  final String? id;
  final String? preferredLanguage;
  final String? updatedAt;
  final bool? success;
  final String? message;
  final String? statusCode;

  LanguagePreferenceModel({
    this.id,
    this.preferredLanguage,
    this.updatedAt,
    this.success,
    this.message,
    this.statusCode,
  });

  @override
  LanguagePreferenceModel fromJson(Map<String, dynamic> json) {
    final dataMap = json['data'] as Map<String, dynamic>? ?? json;

    return LanguagePreferenceModel(
      id: dataMap['id'] as String?,
      preferredLanguage: dataMap['preferredLanguage'] as String?,
      updatedAt: dataMap['updatedAt'] as String?,
      success: json['success'] as bool?,
      message: json['message'] as String?,
      statusCode: json['statusCode']?.toString(),
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'data': {
        'id': id,
        'preferredLanguage': preferredLanguage,
        'updatedAt': updatedAt,
      },
      'success': success,
      'message': message,
      'statusCode': statusCode,
    };
  }
}
