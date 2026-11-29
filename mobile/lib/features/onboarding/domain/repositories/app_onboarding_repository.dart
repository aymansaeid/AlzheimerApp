abstract class AppOnboardingRepository {
  bool get isOnboardingCompletedSync;

  Future<bool> hasCompletedOnboarding();

  Future<void> completeOnboarding();
}
