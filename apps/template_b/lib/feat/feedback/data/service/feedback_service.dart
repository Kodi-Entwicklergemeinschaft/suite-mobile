import 'package:network/network.dart';
import 'package:dartz/dartz.dart';
import 'package:template_b/core/constants/api_endpoints.dart';
import 'package:template_b/feat/feedback/model/request/feedback_request_model.dart';
import 'package:template_b/feat/feedback/model/response/feedback_response_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:template_b/core/utils/config_mode.dart';

final feedbackServiceProvider = Provider(
  (ref) => FeedbackService(apiHelper: ref.read(apiHelperProvider)),
);

class FeedbackService {
  ApiHelper apiHelper;

  FeedbackService({required this.apiHelper});

  Future<Either<Exception, FeedbackResponseModel>> submit(
    FeedbackRequestModel params,
  ) async {
    if (!isLiveMode) return Right(FeedbackResponseModel());
    final result = await apiHelper.postRequest(
      path: ApiEndpoints.feedbackConfig,
      create: () => FeedbackResponseModel(),
      body: params.toJson(),
    );
    return result.fold(
      (failure) => Left(failure),
      (response) => Right(response),
    );
  }
}
