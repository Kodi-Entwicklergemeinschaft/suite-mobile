import 'package:dartz/dartz.dart';
import 'package:onboarding/data/models/onboarding_screen_fields_response_model.dart';
import 'package:onboarding/data/models/onboarding_screens_response_model.dart';

abstract class OnboardingRepo {
  Future<Either<Exception, OnboardingScreensResponseModel>> getScreens();

  Future<Either<Exception, OnboardingScreenFieldsResponseModel>>
  getScreenFields(String screenType);
}
