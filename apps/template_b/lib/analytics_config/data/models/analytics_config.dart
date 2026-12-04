/// Resolved analytics config for the current tenant.
///
/// Distinct from [AnalyticsConfigResponseModel] (the raw API envelope) so
/// that a failed/disabled fetch can be represented uniformly regardless of
/// *why* it's disabled (explicit `isEnabled: false`, network error, or
/// missing `data`).
class AnalyticsConfig {
  const AnalyticsConfig({
    required this.isEnabled,
    required this.matomoUrl,
    required this.siteId,
    this.tokenAuth,
    this.contentBaseUrl,
  });

  const AnalyticsConfig.disabled()
    : isEnabled = false,
      matomoUrl = '',
      siteId = '',
      tokenAuth = null,
      contentBaseUrl = null;

  final bool isEnabled;
  final String matomoUrl;
  final String siteId;

  /// Matomo API auth token, required for the bulk tracking requests
  /// `matomo_tracker` sends — without it Matomo accepts the request
  /// (`{"status":"success","tracked":1}`) but silently drops the hit.
  final String? tokenAuth;

  /// Tenant-specific "Page URL" host reported to Matomo for every hit.
  ///
  /// `/app-config/analytics` doesn't return this key yet — until backend
  /// adds it, [MatomoAnalyticsService] falls back to a placeholder itself.
  /// Once backend starts sending it, it flows through automatically with no
  /// further mobile-side change needed.
  final String? contentBaseUrl;
}
