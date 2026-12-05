import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network/network.dart';
import 'package:onboarding/data/models/onboarding_screen_fields_response_model.dart';
import 'package:onboarding/data/repo_impl/onboarding_repo_impl.dart';
import 'package:onboarding/domain/repo/onboarding_repo.dart';

final getOnboardingScreenFieldsUseCaseProvider = Provider(
  (ref) => GetOnboardingScreenFieldsUseCase(
    onboardingRepo: ref.read(onboardingRepoImplProvider),
  ),
);

class GetOnboardingScreenFieldsUseCase
    implements BaseUseCase<OnboardingScreenFieldsResponseModel, String> {
  final OnboardingRepo onboardingRepo;

  GetOnboardingScreenFieldsUseCase({required this.onboardingRepo});

  @override
  Future<Either<Exception, OnboardingScreenFieldsResponseModel>> call(
    String screenType,
  ) async {
    return await onboardingRepo.getScreenFields(screenType);
  }
}
