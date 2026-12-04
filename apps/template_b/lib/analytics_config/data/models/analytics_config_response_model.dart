import 'package:network/network.dart';
import 'package:template_b/analytics_config/data/models/analytics_config.dart';

/// Raw envelope for `GET /api/app-config/analytics`.
///
/// Response shape: `{ isEnabled, matomoUrl, siteId, tokenAuth, contentBaseUrl }`.
/// `siteId` is modeled as a String since matomo_tracker's `initialize` takes
/// `siteId` as a String, even though the backend returns it as a JSON number.
/// `contentBaseUrl` isn't sent by the backend yet — reading it as `null` when
/// absent is intentional, see [AnalyticsConfig.contentBaseUrl].
class AnalyticsConfigResponseModel
    implements BaseModel<AnalyticsConfigResponseModel> {
  AnalyticsConfigResponseModel({this.data});

  final AnalyticsConfig? data;

  @override
  AnalyticsConfigResponseModel fromJson(Map<String, dynamic> json) {
    // Envelope shape: { success, data: { isEnabled, matomoUrl, siteId } }
    final data = json['data'] as Map<String, dynamic>?;
    if (data == null) return AnalyticsConfigResponseModel();

    return AnalyticsConfigResponseModel(
      data: AnalyticsConfig(
        isEnabled: data['isEnabled'] as bool? ?? false,
        matomoUrl: data['matomoUrl'] as String? ?? '',
        siteId: data['siteId']?.toString() ?? '',
        tokenAuth: data['tokenAuth'] as String?,
        contentBaseUrl: data['contentBaseUrl'] as String?,
      ),
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'isEnabled': data?.isEnabled,
      'matomoUrl': data?.matomoUrl,
      'siteId': data?.siteId,
      'tokenAuth': data?.tokenAuth,
      'contentBaseUrl': data?.contentBaseUrl,
    };
  }
}
