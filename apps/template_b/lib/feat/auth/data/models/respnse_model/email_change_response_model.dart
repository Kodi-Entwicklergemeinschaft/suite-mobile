import 'package:network/network.dart';

/// Response model for both email-change endpoints (request + confirm)
class EmailChangeResponseModel extends BaseModel<EmailChangeResponseModel> {
  final bool? success;
  final String? message;
  final String? timestamp;
  final String? path;
  final int? statusCode;

  EmailChangeResponseModel({
    this.success,
    this.message,
    this.timestamp,
    this.path,
    this.statusCode,
  });

  @override
  EmailChangeResponseModel fromJson(Map<String, dynamic> json) {
    return EmailChangeResponseModel(
      success: json['success'] as bool?,
      message: json['message'] as String?,
      timestamp: json['timestamp'] as String?,
      path: json['path'] as String?,
      statusCode: json['statusCode'] as int?,
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'message': message,
      'timestamp': timestamp,
      'path': path,
      'statusCode': statusCode,
    };
  }

  EmailChangeResponseModel copyWith({
    bool? success,
    String? message,
    String? timestamp,
    String? path,
    int? statusCode,
  }) {
    return EmailChangeResponseModel(
      success: success ?? this.success,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      path: path ?? this.path,
      statusCode: statusCode ?? this.statusCode,
    );
  }
}
