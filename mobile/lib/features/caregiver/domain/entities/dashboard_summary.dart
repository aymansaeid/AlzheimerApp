import 'package:equatable/equatable.dart';
import '../../../medication/domain/entities/medicine_log.dart';
import '../../../notifications/domain/entities/alert_entity.dart';

enum PatientZoneStatus {
  noSafeZone,
  insideSafeZone,
  outsideSafeZone;

  static PatientZoneStatus? fromInt(int? value) {
    return switch (value) {
      0 => PatientZoneStatus.noSafeZone,
      1 => PatientZoneStatus.insideSafeZone,
      2 => PatientZoneStatus.outsideSafeZone,
      _ => null,
    };
  }

  int toInt() {
    return switch (this) {
      PatientZoneStatus.noSafeZone => 0,
      PatientZoneStatus.insideSafeZone => 1,
      PatientZoneStatus.outsideSafeZone => 2,
    };
  }
}

class DashboardSummary extends Equatable {
  final String patientId;
  final String? patientName;
  final String? profilePhotoUrl;
  final double? lastLatitude;
  final double? lastLongitude;
  final PatientZoneStatus? zoneStatus;
  final DateTime? lastSeenAt;
  final int? batteryLevel;
  final bool? isCharging;
  final int unreadAlertCount;
  final AlertEntity? latestAlert;
  final int medsTakenToday;
  final int totalMedsToday;
  final List<MedicineLog> upcomingMeds;
  final bool? currentUserIsAdmin;

  const DashboardSummary({
    required this.patientId,
    this.patientName,
    this.profilePhotoUrl,
    this.lastLatitude,
    this.lastLongitude,
    this.zoneStatus,
    this.lastSeenAt,
    this.batteryLevel,
    this.isCharging,
    required this.unreadAlertCount,
    this.latestAlert,
    required this.medsTakenToday,
    required this.totalMedsToday,
    this.upcomingMeds = const [],
    this.currentUserIsAdmin,
  });

  bool get hasLocationData => lastLatitude != null && lastLongitude != null;

  bool get isOutsideSafeZone => zoneStatus == PatientZoneStatus.outsideSafeZone;

  bool get isPatientSafe => !isOutsideSafeZone;

  DashboardSummary copyWith({
    String? patientId,
    String? patientName,
    String? profilePhotoUrl,
    double? lastLatitude,
    double? lastLongitude,
    PatientZoneStatus? zoneStatus,
    DateTime? lastSeenAt,
    int? batteryLevel,
    bool? isCharging,
    int? unreadAlertCount,
    AlertEntity? latestAlert,
    bool clearLatestAlert = false,
    int? medsTakenToday,
    int? totalMedsToday,
    List<MedicineLog>? upcomingMeds,
    bool? currentUserIsAdmin,
  }) {
    return DashboardSummary(
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      lastLatitude: lastLatitude ?? this.lastLatitude,
      lastLongitude: lastLongitude ?? this.lastLongitude,
      zoneStatus: zoneStatus ?? this.zoneStatus,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      isCharging: isCharging ?? this.isCharging,
      unreadAlertCount: unreadAlertCount ?? this.unreadAlertCount,
      latestAlert: clearLatestAlert ? null : (latestAlert ?? this.latestAlert),
      medsTakenToday: medsTakenToday ?? this.medsTakenToday,
      totalMedsToday: totalMedsToday ?? this.totalMedsToday,
      upcomingMeds: upcomingMeds ?? this.upcomingMeds,
      currentUserIsAdmin: currentUserIsAdmin ?? this.currentUserIsAdmin,
    );
  }

  @override
  List<Object?> get props => [
        patientId,
        patientName,
        profilePhotoUrl,
        lastLatitude,
        lastLongitude,
        zoneStatus,
        lastSeenAt,
        batteryLevel,
        isCharging,
        unreadAlertCount,
        latestAlert,
        medsTakenToday,
        totalMedsToday,
        upcomingMeds,
        currentUserIsAdmin,
      ];
}
