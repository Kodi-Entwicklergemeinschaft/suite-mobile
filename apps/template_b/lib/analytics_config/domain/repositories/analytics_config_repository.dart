import 'package:dartz/dartz.dart';
import 'package:template_b/analytics_config/data/models/analytics_config.dart';

abstract class AnalyticsConfigRepository {
  /// Never returns `Left` — a failed fetch resolves to
  /// [AnalyticsConfig.disabled] so analytics failures never surface to
  /// callers or block app boot. Analytics is optional; per the backend
  /// contract, "call fails" and "isEnabled: false" are handled identically.
  Future<Either<Exception, AnalyticsConfig>> getAnalyticsConfig();
}
