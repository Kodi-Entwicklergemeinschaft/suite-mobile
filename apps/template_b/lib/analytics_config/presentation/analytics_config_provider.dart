import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/analytics_config/data/models/analytics_config.dart';
import 'package:template_b/analytics_config/domain/usecases/get_analytics_config_usecase.dart';

/// Fetched once per app session (lazily, on first read). Failures/disabled
/// tenants resolve to [AnalyticsConfig.disabled] — never an [AsyncError] —
/// since [GetAnalyticsConfigUseCase] never returns `Left`.
final analyticsConfigProvider = FutureProvider<AnalyticsConfig>((ref) async {
  final usecase = ref.watch(getAnalyticsConfigUseCaseProvider);
  final result = await usecase(const NoParams());
  return result.fold(
    (_) => const AnalyticsConfig.disabled(),
    (config) => config,
  );
});
