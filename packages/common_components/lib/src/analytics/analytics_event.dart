/// Typed payload for [AnalyticsService.logEvent].
///
/// Every call site was building the same `{eventCategory, eventAction,
/// eventName, eventValue}` map by hand — this replaces that with fields the
/// compiler checks, so a typo like `eventCategry` fails at compile time
/// instead of silently no-oping in Matomo.
class AnalyticsEvent {
  const AnalyticsEvent({
    required this.category,
    required this.action,
    required this.name,
    this.value,
  });

  final String category;
  final String action;
  final String name;
  final num? value;
}
