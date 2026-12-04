import 'package:network/network.dart';
import 'package:template_b/analytics_config/data/models/analytics_config_response_model.dart';
import 'package:template_b/core/constants/api_endpoints.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/core/utils/config_mode.dart';

abstract class AnalyticsConfigRemoteDataSource {
  Future<Either<Exception, AnalyticsConfigResponseModel>>
  fetchAnalyticsConfig();
}

class AnalyticsConfigRemoteDataSourceImpl
    implements AnalyticsConfigRemoteDataSource {
  AnalyticsConfigRemoteDataSourceImpl(this._apiHelper);

  final ApiHelper _apiHelper;

  @override
  Future<Either<Exception, AnalyticsConfigResponseModel>>
  fetchAnalyticsConfig() async {
    // Offline/demo mode: no analytics config, so analytics stays disabled (no
    // consent dialog, no tracking) and no request is made.
    if (!isLiveMode) return Right(AnalyticsConfigResponseModel());
    final result = await _apiHelper.getRequest<AnalyticsConfigResponseModel>(
      path: ApiEndpoints.analyticsConfig,
      create: () => AnalyticsConfigResponseModel(),
    );
    return result.fold((error) => Left(error), (response) => Right(response));
  }
}

final analyticsConfigRemoteDataSourceProvider =
    Provider<AnalyticsConfigRemoteDataSource>((ref) {
      final apiHelper = ref.watch(apiHelperProvider);
      return AnalyticsConfigRemoteDataSourceImpl(apiHelper);
    });
