import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/analytics_config/data/datasources/analytics_config_remote_datasource.dart';
import 'package:template_b/analytics_config/data/models/analytics_config.dart';
import 'package:template_b/analytics_config/domain/repositories/analytics_config_repository.dart';

class AnalyticsConfigRepositoryImpl implements AnalyticsConfigRepository {
  AnalyticsConfigRepositoryImpl({required this.remoteDataSource});

  final AnalyticsConfigRemoteDataSource remoteDataSource;

  @override
  Future<Either<Exception, AnalyticsConfig>> getAnalyticsConfig() async {
    final result = await remoteDataSource.fetchAnalyticsConfig();

    return result.fold((_) => const Right(AnalyticsConfig.disabled()), (
      response,
    ) {
      final config = response.data;
      if (config == null || !config.isEnabled) {
        return const Right(AnalyticsConfig.disabled());
      }
      return Right(
        AnalyticsConfig(
          isEnabled: true,
          matomoUrl: config.matomoUrl,
          siteId: config.siteId,
          tokenAuth: config.tokenAuth,
          contentBaseUrl: config.contentBaseUrl,
        ),
      );
    });
  }
}

final analyticsConfigRepositoryProvider = Provider<AnalyticsConfigRepository>((
  ref,
) {
  return AnalyticsConfigRepositoryImpl(
    remoteDataSource: ref.watch(analyticsConfigRemoteDataSourceProvider),
  );
});
