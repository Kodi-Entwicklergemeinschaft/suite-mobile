import 'package:network/network.dart';

class NotificationPrefsResponseModel
    implements BaseModel<NotificationPrefsResponseModel> {
  bool? success;
  NotificationPrefsData? data;
  String? message;
  int? statusCode;

  NotificationPrefsResponseModel({
    this.success,
    this.data,
    this.message,
    this.statusCode,
  });

  @override
  NotificationPrefsResponseModel fromJson(Map<String, dynamic> json) {
    return NotificationPrefsResponseModel(
      success: json['success'] as bool?,
      data: json['data'] is Map<String, dynamic>
          ? NotificationPrefsData.fromJson(json['data'] as Map<String, dynamic>)
          : null,
      message: json['message'] as String?,
      statusCode: json['statusCode'] is int
          ? json['statusCode'] as int
          : int.tryParse(json['statusCode']?.toString() ?? ''),
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'data': data?.toJson(),
      'message': message,
      'statusCode': statusCode,
    };
  }
}

class NotificationPrefsData {
  final bool? notificationsEnabled;
  final bool? newsletterSubscribed;

  /// Gates visibility of the waste-calendar-notification toggle in Settings —
  /// distinct from the toggle's actual on/off status, which lives behind its
  /// own endpoint (see `WasteCalendarNotificationService` in the shared
  /// `notifications` package).
  final bool? wasteCalendarNotificationsEnabled;

  NotificationPrefsData({
    this.notificationsEnabled,
    this.newsletterSubscribed,
    this.wasteCalendarNotificationsEnabled,
  });

  factory NotificationPrefsData.fromJson(Map<String, dynamic> json) {
    return NotificationPrefsData(
      notificationsEnabled: json['notificationsEnabled'] as bool?,
      // The backend's GET response field is `newsletterSubscription`, not
      // `newsletterSubscribed` — and it's a subscription object/id when
      // subscribed, null otherwise, not a plain boolean. The PATCH request
      // body still uses `newsletterSubscribed` as a boolean (see
      // ProfileService) — two different field names/shapes for the same
      // concept on the request vs response side of this endpoint.
      newsletterSubscribed: json['newsletterSubscription'] != null,
      wasteCalendarNotificationsEnabled:
          json['wasteCalendarNotificationsEnabled'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'notificationsEnabled': notificationsEnabled,
      'newsletterSubscription': newsletterSubscribed == true ? true : null,
      'wasteCalendarNotificationsEnabled': wasteCalendarNotificationsEnabled,
    };
  }
}
