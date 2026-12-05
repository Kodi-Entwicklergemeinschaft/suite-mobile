import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:onboarding/data/models/onboarding_screens_response_model.dart';
import 'package:onboarding/data/repo_impl/onboarding_repo_impl.dart';
import 'package:onboarding/domain/repo/onboarding_repo.dart';

final getOnboardingScreensUseCaseProvider = Provider(
  (ref) => GetOnboardingScreensUseCase(
    onboardingRepo: ref.read(onboardingRepoImplProvider),
  ),
);

class GetOnboardingScreensUseCase
    implements BaseUseCase<OnboardingScreensResponseModel, NoParams> {
  final OnboardingRepo onboardingRepo;

  GetOnboardingScreensUseCase({required this.onboardingRepo});

  @override
  Future<Either<Exception, OnboardingScreensResponseModel>> call(
    NoParams params,
  ) async {
    return await onboardingRepo.getScreens();
  }
}
