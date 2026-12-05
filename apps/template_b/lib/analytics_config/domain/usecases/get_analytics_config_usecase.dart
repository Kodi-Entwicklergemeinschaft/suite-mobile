import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:template_b/analytics_config/data/models/analytics_config.dart';
import 'package:template_b/analytics_config/data/repositories/analytics_config_repository_impl.dart';
import 'package:template_b/analytics_config/domain/repositories/analytics_config_repository.dart';

final getAnalyticsConfigUseCaseProvider = Provider<GetAnalyticsConfigUseCase>((
  ref,
) {
  final repository = ref.watch(analyticsConfigRepositoryProvider);
  return GetAnalyticsConfigUseCase(repository: repository);
});

class GetAnalyticsConfigUseCase
    implements BaseUseCase<AnalyticsConfig, NoParams> {
  GetAnalyticsConfigUseCase({required this.repository});

  final AnalyticsConfigRepository repository;

  @override
  Future<Either<Exception, AnalyticsConfig>> call(NoParams params) async {
    return repository.getAnalyticsConfig();
  }
}
