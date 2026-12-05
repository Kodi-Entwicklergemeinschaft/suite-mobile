/// Route name splash navigates to once bootstrap succeeds.
class SplashDestination {
  SplashDestination._();

  static const String bottomNavigation = 'bottom_navigation';
  static const String onboarding = 'onboarding';
}

/// State representing splash screen loading status
class SplashState {
  final bool isLoading;
  final bool isSuccess;
  final String? error;
  final String destination;

  const SplashState({
    this.isLoading = true,
    this.isSuccess = false,
    this.error,
    this.destination = SplashDestination.bottomNavigation,
  });

  bool get hasError => error != null;

  SplashState copyWith({
    bool? isLoading,
    bool? isSuccess,
    String? error,
    String? destination,
  }) {
    return SplashState(
      isLoading: isLoading ?? this.isLoading,
      isSuccess: isSuccess ?? this.isSuccess,
      error: error ?? this.error,
      destination: destination ?? this.destination,
    );
  }
}
