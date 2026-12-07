import 'package:equatable/equatable.dart';

class AlertEntity extends Equatable {
  final String id;
  final String patientId;
  final int alertType;
  final String message;
  final bool isRead;
  final DateTime sentAt;
  final String? referenceId;

  const AlertEntity({
    required this.id,
    required this.patientId,
    required this.alertType,
    required this.message,
    required this.isRead,
    required this.sentAt,
    this.referenceId,
  });

  bool get isSafeZoneAlert => alertType == 0;
  bool get isMedicationAlert => alertType == 2;
  bool get isEmergencyAlert => alertType == 3;
  bool get isLocationLostAlert => alertType == 5;

  AlertEntity copyWith({
    String? id,
    String? patientId,
    int? alertType,
    String? message,
    bool? isRead,
    DateTime? sentAt,
    String? referenceId,
  }) {
    return AlertEntity(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      alertType: alertType ?? this.alertType,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
      sentAt: sentAt ?? this.sentAt,
      referenceId: referenceId ?? this.referenceId,
    );
  }

  @override
  List<Object?> get props => [
        id,
        patientId,
        alertType,
        message,
        isRead,
        sentAt,
        referenceId,
      ];
}
