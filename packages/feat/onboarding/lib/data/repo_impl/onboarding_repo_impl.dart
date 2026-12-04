import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:onboarding/data/models/onboarding_screen_fields_response_model.dart';
import 'package:onboarding/data/models/onboarding_screens_response_model.dart';
import 'package:onboarding/data/service/onboarding_service.dart';
import 'package:onboarding/domain/repo/onboarding_repo.dart';

final onboardingRepoImplProvider = Provider(
  (ref) => OnboardingRepoImpl(
    onboardingService: ref.read(onboardingServiceProvider),
  ),
);

class OnboardingRepoImpl implements OnboardingRepo {
  final OnboardingService onboardingService;

  OnboardingRepoImpl({required this.onboardingService});

  @override
  Future<Either<Exception, OnboardingScreensResponseModel>> getScreens() async {
    final res = await onboardingService.getScreens();
    return res.fold((l) => Left(l), (r) => Right(r));
  }

  @override
  Future<Either<Exception, OnboardingScreenFieldsResponseModel>>
  getScreenFields(String screenType) async {
    final res = await onboardingService.getScreenFields(screenType);
    return res.fold((l) => Left(l), (r) => Right(r));
  }
}
