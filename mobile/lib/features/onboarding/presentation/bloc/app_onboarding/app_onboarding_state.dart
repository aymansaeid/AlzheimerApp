import 'package:equatable/equatable.dart';

class AppOnboardingState extends Equatable {
  final int currentPage;
  final int totalPages;
  final bool isCompleting;
  final bool isCompleted;

  const AppOnboardingState({
    this.currentPage = 0,
    this.totalPages = 4,
    this.isCompleting = false,
    this.isCompleted = false,
  });

  bool get isLastPage => currentPage >= totalPages - 1;

  AppOnboardingState copyWith({
    int? currentPage,
    int? totalPages,
    bool? isCompleting,
    bool? isCompleted,
  }) {
    return AppOnboardingState(
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      isCompleting: isCompleting ?? this.isCompleting,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  @override
  List<Object?> get props => [
        currentPage,
        totalPages,
        isCompleting,
        isCompleted,
      ];
}
