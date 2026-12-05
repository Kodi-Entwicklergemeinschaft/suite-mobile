class AnalyticsConstants {
  AnalyticsConstants._();

  /// TODO(backend): confirm the real Matomo custom-dimension id once the
  /// backend allocates one (see `/app-config/analytics` response — it does
  /// not carry a `userTypeDimensionId` yet). A wrong id silently no-ops in
  /// Matomo rather than erroring, so this must be updated before any tenant
  /// relies on user-type segmentation in the dashboard.
  static const int userTypeDimensionId = 1;
}
