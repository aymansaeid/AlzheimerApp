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
  final String? actionError;

  const AlertLoaded({
    required this.alerts,
    this.markingReadIds = const {},
    this.isMarkingAllRead = false,
    this.actionError,
  });

  int get unreadCount => alerts.where((a) => !a.isRead).length;

  AlertLoaded copyWith({
    List<AlertEntity>? alerts,
    Set<String>? markingReadIds,
    bool? isMarkingAllRead,
    String? actionError,
    bool clearActionError = false,
  }) {
    return AlertLoaded(
      alerts: alerts ?? this.alerts,
      markingReadIds: markingReadIds ?? this.markingReadIds,
      isMarkingAllRead: isMarkingAllRead ?? this.isMarkingAllRead,
      actionError: clearActionError ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
        alerts,
        markingReadIds,
        isMarkingAllRead,
        actionError,
      ];
}

class AlertError extends AlertState {
  final String message;

  const AlertError(this.message);

  @override
  List<Object?> get props => [message];
}
