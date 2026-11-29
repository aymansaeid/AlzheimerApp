import 'package:injectable/injectable.dart';

import '../repositories/app_onboarding_repository.dart';

@injectable
class CheckOnboardingStatusUseCase {
  final AppOnboardingRepository repository;

  CheckOnboardingStatusUseCase(this.repository);

  Future<bool> call() {
    return repository.hasCompletedOnboarding();
  }
}
