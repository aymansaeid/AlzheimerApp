import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../domain/usecases/complete_onboarding_usecase.dart';
import 'app_onboarding_state.dart';

@injectable
class AppOnboardingCubit extends Cubit<AppOnboardingState> {
  final CompleteOnboardingUseCase _completeOnboardingUseCase;

  AppOnboardingCubit(
    this._completeOnboardingUseCase, {
    @factoryParam int? totalPages,
  }) : super(AppOnboardingState(totalPages: totalPages ?? 4));

  void pageChanged(int index) {
    if (index < 0 || index >= state.totalPages || index == state.currentPage) {
      return;
    }
    emit(state.copyWith(currentPage: index));
  }

  Future<void> nextPage() async {
    if (state.isLastPage) {
      await complete();
      return;
    }
    emit(state.copyWith(currentPage: state.currentPage + 1));
  }

  Future<void> complete() async {
    if (state.isCompleting || state.isCompleted) {
      return;
    }
    emit(state.copyWith(isCompleting: true));
    try {
      await _completeOnboardingUseCase();
    } finally {
      if (!isClosed) {
        emit(state.copyWith(isCompleting: false, isCompleted: true));
      }
    }
  }
}
