import 'package:equatable/equatable.dart';
import '../../domain/entities/alert_entity.dart';

abstract class AlertState extends Equatable {
  const AlertState();

  @override
  List<Object?> get props => [];
}

class AlertInitial extends AlertState {}

class AlertLoading extends AlertState {}

class AlertLoaded extends AlertState {
  final List<AlertEntity> alerts;
  final Set<String> markingReadIds;
  final bool isMarkingAllRead;
  final Set<String> deletingIds;
  final bool isDeletingAll;
  final String? actionError;

  const AlertLoaded({
    required this.alerts,
    this.markingReadIds = const {},
    this.isMarkingAllRead = false,
    this.deletingIds = const {},
    this.isDeletingAll = false,
    this.actionError,
  });

  int get unreadCount => alerts.where((a) => !a.isRead).length;

  AlertLoaded copyWith({
    List<AlertEntity>? alerts,
    Set<String>? markingReadIds,
    bool? isMarkingAllRead,
    Set<String>? deletingIds,
    bool? isDeletingAll,
    String? actionError,
    bool clearActionError = false,
  }) {
    return AlertLoaded(
      alerts: alerts ?? this.alerts,
      markingReadIds: markingReadIds ?? this.markingReadIds,
      isMarkingAllRead: isMarkingAllRead ?? this.isMarkingAllRead,
      deletingIds: deletingIds ?? this.deletingIds,
      isDeletingAll: isDeletingAll ?? this.isDeletingAll,
      actionError: clearActionError ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
        alerts,
        markingReadIds,
        isMarkingAllRead,
        deletingIds,
        isDeletingAll,
        actionError,
      ];
}

class AlertError extends AlertState {
  final String message;

  const AlertError(this.message);

  @override
  List<Object?> get props => [message];
}
