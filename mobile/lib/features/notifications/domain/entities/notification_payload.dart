import 'dart:convert';
import 'package:equatable/equatable.dart';

enum NotificationActionType {
  safeZoneExit,
  safeZoneReturn,
  locationLost,
  locationRestored,
  emergencySos,
  medicationMissed,
  medicationReminder,
  roleUpdated,
  careTeamJoined,
  careTeamRemoved,
  unknown,
}

class NotificationPayload extends Equatable {
  final NotificationActionType actionType;
  final String rawType;
  final String? patientId;
  final String? patientName;
  final String? zoneName;
  final String? medicineLogId;
  final String? medicineId;
  final String? medicineName;
  final String? scheduledTime;
  final String? alertId;
  final String? memberName;
  final String? message;
  final double? latitude;
  final double? longitude;
  final bool isReminder;
  final int? minutesOutside;
  final DateTime? lastSeenAt;
  final int? minutesSilent;
  final int? batteryLevel;
  final Map<String, dynamic> rawData;

  const NotificationPayload({
    required this.actionType,
    required this.rawType,
    this.patientId,
    this.patientName,
    this.zoneName,
    this.medicineLogId,
    this.medicineId,
    this.medicineName,
    this.scheduledTime,
    this.alertId,
    this.memberName,
    this.message,
    this.latitude,
    this.longitude,
    this.isReminder = false,
    this.minutesOutside,
    this.lastSeenAt,
    this.minutesSilent,
    this.batteryLevel,
    this.rawData = const {},
  });

  factory NotificationPayload.fromMap(Map<String, dynamic> data) {
    final rawType = data['type']?.toString().trim() ?? '';
    final actionType = switch (rawType) {
      'SAFEZONE_EXIT' => NotificationActionType.safeZoneExit,
      'SAFEZONE_RETURN' => NotificationActionType.safeZoneReturn,
      'LOCATION_LOST' => NotificationActionType.locationLost,
      'LOCATION_RESTORED' => NotificationActionType.locationRestored,
      'EMERGENCY_SOS' => NotificationActionType.emergencySos,
      'MEDICATION_MISSED' ||
      'MEDICATION_DELAYED' => NotificationActionType.medicationMissed,
      'MEDICATION_REMINDER' ||
      'MED_REMINDER' => NotificationActionType.medicationReminder,
      'ROLE_UPDATED' || 'ADMIN_GRANTED' => NotificationActionType.roleUpdated,
      'CARE_TEAM_JOINED' => NotificationActionType.careTeamJoined,
      'CARE_TEAM_REMOVED' => NotificationActionType.careTeamRemoved,
      _ => NotificationActionType.unknown,
    };

    return NotificationPayload(
      actionType: actionType,
      rawType: rawType,
      patientId: _readNonEmptyString(data['patientId']),
      patientName: _readNonEmptyString(data['patientName']),
      zoneName: _readNonEmptyString(data['zoneName']),
      medicineLogId: _readNonEmptyString(data['medicineLogId']),
      medicineId: _readNonEmptyString(data['medicineId']),
      medicineName: _readNonEmptyString(data['medicineName']),
      scheduledTime:
          _readNonEmptyString(data['scheduledTime']) ??
          _readNonEmptyString(data['scheduleTime']),
      alertId: _readNonEmptyString(data['alertId']),
      memberName: _readNonEmptyString(data['memberName']),
      message: _readNonEmptyString(data['message']),
      latitude: _parseDouble(data['latitude']),
      longitude: _parseDouble(data['longitude']),
      isReminder: _parseBool(data['isReminder']),
      minutesOutside: _parseInt(data['minutesOutside']),
      lastSeenAt: _parseDateTime(data['lastSeenAt']),
      minutesSilent: _parseInt(data['minutesSilent']),
      batteryLevel: _parseInt(data['batteryLevel']),
      rawData: Map<String, dynamic>.unmodifiable(data),
    );
  }

  static NotificationPayload? tryFromJsonString(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, dynamic>) {
        return NotificationPayload.fromMap(decoded);
      }
      if (decoded is Map) {
        return NotificationPayload.fromMap(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static String? _readNonEmptyString(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim());
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim());
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    return value?.toString().trim().toLowerCase() == 'true';
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString().trim())?.toLocal();
  }

  bool get isCaregiverAction => switch (actionType) {
    NotificationActionType.safeZoneExit ||
    NotificationActionType.safeZoneReturn ||
    NotificationActionType.locationLost ||
    NotificationActionType.locationRestored ||
    NotificationActionType.emergencySos ||
    NotificationActionType.medicationMissed ||
    NotificationActionType.roleUpdated ||
    NotificationActionType.careTeamJoined ||
    NotificationActionType.careTeamRemoved => true,
    _ => false,
  };

  bool get isPatientAction =>
      actionType == NotificationActionType.medicationReminder;

  bool get isAlertCenterEvent => switch (actionType) {
    NotificationActionType.safeZoneExit => !isReminder,
    NotificationActionType.emergencySos ||
    NotificationActionType.medicationMissed ||
    NotificationActionType.locationLost => true,
    _ => false,
  };

  bool get isLocationStatusEvent => switch (actionType) {
    NotificationActionType.safeZoneExit ||
    NotificationActionType.safeZoneReturn ||
    NotificationActionType.locationLost ||
    NotificationActionType.locationRestored => true,
    _ => false,
  };

  bool get isCareTeamEvent => switch (actionType) {
    NotificationActionType.roleUpdated ||
    NotificationActionType.careTeamJoined ||
    NotificationActionType.careTeamRemoved => true,
    _ => false,
  };

  String get dedupKey {
    final base =
        '$rawType|${alertId ?? medicineLogId ?? medicineId ?? patientId ?? ''}';
    if (actionType == NotificationActionType.safeZoneExit && isReminder) {
      return '$base|reminder:${minutesOutside ?? ''}';
    }
    if (actionType == NotificationActionType.locationLost) {
      return '$base|${lastSeenAt?.millisecondsSinceEpoch ?? minutesSilent ?? ''}';
    }
    return base;
  }

  String? resolveRouteForRole(String role) {
    if (role == 'caregiver') {
      return switch (actionType) {
        NotificationActionType.safeZoneExit ||
        NotificationActionType.safeZoneReturn ||
        NotificationActionType.locationLost ||
        NotificationActionType.locationRestored ||
        NotificationActionType.emergencySos =>
          patientId != null
              ? '/caregiver/map?patientId=${Uri.encodeQueryComponent(patientId!)}'
              : '/caregiver/map',
        NotificationActionType.medicationMissed =>
          patientId != null
              ? '/caregiver/medications?patientId=${Uri.encodeQueryComponent(patientId!)}'
              : '/caregiver/medications',
        NotificationActionType.roleUpdated ||
        NotificationActionType.careTeamJoined => '/caregiver/network',
        NotificationActionType.careTeamRemoved ||
        NotificationActionType.unknown => '/caregiver/dashboard',
        NotificationActionType.medicationReminder => null,
      };
    }

    if (role == 'patient') {
      return switch (actionType) {
        NotificationActionType.medicationReminder => '/patient/medications',
        NotificationActionType.unknown => '/patient/home',
        _ => null,
      };
    }

    return null;
  }

  @override
  List<Object?> get props => [
    actionType,
    rawType,
    patientId,
    patientName,
    zoneName,
    medicineLogId,
    medicineId,
    medicineName,
    scheduledTime,
    alertId,
    memberName,
    message,
    latitude,
    longitude,
    isReminder,
    minutesOutside,
    lastSeenAt,
    minutesSilent,
    batteryLevel,
    rawData,
  ];
}
