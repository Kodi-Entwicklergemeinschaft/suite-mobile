class OnboardingSubmitResult {
  final bool success;
  final String? successMessage;
  final String? errorMessage;

  const OnboardingSubmitResult.success([this.successMessage])
    : success = true,
      errorMessage = null;

  const OnboardingSubmitResult.failure(this.errorMessage)
    : success = false,
      successMessage = null;
}
