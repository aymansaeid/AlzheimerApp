import '../../domain/entities/alert_entity.dart';

class AlertModel extends AlertEntity {
  const AlertModel({
    required super.id,
    required super.patientId,
    required super.alertType,
    required super.message,
    required super.isRead,
    required super.sentAt,
    super.referenceId,
  });

  factory AlertModel.fromJson(Map<String, dynamic> json) {
    final rawType = json['alertType'];
    final int parsedType = rawType is int
        ? rawType
        : (rawType is num
              ? rawType.toInt()
              : int.tryParse(rawType?.toString() ?? '') ?? 0);

    final rawReferenceId =
        json['medicationId'] ??
        json['medicineLogId'] ??
        json['relatedEntityId'] ??
        json['referenceId'];
    final parsedReferenceId = rawReferenceId?.toString();

    return AlertModel(
      id: json['id']?.toString() ?? '',
      patientId: json['patientId']?.toString() ?? '',
      alertType: parsedType,
      message: json['message']?.toString() ?? '',
      isRead: json['isRead'] == true,
      sentAt:
          DateTime.tryParse(json['sentAt']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      referenceId: (parsedReferenceId != null && parsedReferenceId.isNotEmpty)
          ? parsedReferenceId
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patientId': patientId,
      'alertType': alertType,
      'message': message,
      'isRead': isRead,
      'sentAt': sentAt.toUtc().toIso8601String(),
      if (referenceId != null) 'referenceId': referenceId,
    };
  }
}
