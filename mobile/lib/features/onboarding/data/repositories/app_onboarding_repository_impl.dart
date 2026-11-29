import 'package:injectable/injectable.dart';

import '../../domain/repositories/app_onboarding_repository.dart';
import '../datasources/app_onboarding_local_data_source.dart';

@LazySingleton(as: AppOnboardingRepository)
class AppOnboardingRepositoryImpl implements AppOnboardingRepository {
  final AppOnboardingLocalDataSource _localDataSource;

  bool _isCompleted = false;

  AppOnboardingRepositoryImpl(this._localDataSource);

  @override
  bool get isOnboardingCompletedSync => _isCompleted;

  @override
  Future<bool> hasCompletedOnboarding() async {
    _isCompleted = await _localDataSource.isCompleted();
    return _isCompleted;
  }

  @override
  Future<void> completeOnboarding() async {
    await _localDataSource.markCompleted();
    _isCompleted = true;
  }
}
