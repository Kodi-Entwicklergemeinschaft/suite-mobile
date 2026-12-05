import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:onboarding/constant/onboarding_constants.dart';
import 'package:onboarding/data/models/onboarding_screen_fields_response_model.dart';
import 'package:onboarding/data/models/onboarding_screens_response_model.dart';

final onboardingServiceProvider = Provider(
  (ref) => OnboardingService(apiHelper: ref.read(apiHelperProvider)),
);

class OnboardingService {
  final ApiHelper apiHelper;

  OnboardingService({required this.apiHelper});

  Future<Either<Exception, OnboardingScreensResponseModel>> getScreens() async {
    final result = await apiHelper.getRequest<OnboardingScreensResponseModel>(
      path: OnboardingConstants.onboardingScreensConfig,
      create: () => OnboardingScreensResponseModel(),
    );
    return result.fold(
      (failure) => Left(failure),
      (response) => Right(response),
    );
  }

  Future<Either<Exception, OnboardingScreenFieldsResponseModel>>
  getScreenFields(String screenType) async {
    final result = await apiHelper
        .getRequest<OnboardingScreenFieldsResponseModel>(
          path: OnboardingConstants.onboardingScreenFields(screenType),
          create: () => OnboardingScreenFieldsResponseModel(),
        );
    return result.fold(
      (failure) => Left(failure),
      (response) => Right(response),
    );
  }
}
