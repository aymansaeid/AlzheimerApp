import 'package:injectable/injectable.dart';

import '../repositories/app_onboarding_repository.dart';

@injectable
class CompleteOnboardingUseCase {
  final AppOnboardingRepository repository;

  CompleteOnboardingUseCase(this.repository);

  Future<void> call() {
    return repository.completeOnboarding();
  }
}
