import '../../../medication/data/models/medicine_log_model.dart';
import '../../../notifications/data/models/alert_model.dart';
import '../../domain/entities/dashboard_summary.dart';

class DashboardSummaryModel extends DashboardSummary {
  const DashboardSummaryModel({
    required super.patientId,
    super.patientName,
    super.profilePhotoUrl,
    super.lastLatitude,
    super.lastLongitude,
    super.zoneStatus,
    super.lastSeenAt,
    super.batteryLevel,
    super.isCharging,
    required super.unreadAlertCount,
    super.latestAlert,
    required super.medsTakenToday,
    required super.totalMedsToday,
    super.upcomingMeds = const [],
    super.currentUserIsAdmin,
  });

  factory DashboardSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawPhoto = (json['profilePhotoUrl'] ?? json['profile_photo_url'])
        ?.toString()
        .trim();
    final profilePhotoUrl =
        (rawPhoto != null && rawPhoto.isNotEmpty) ? rawPhoto : null;

    PatientZoneStatus? zoneStatus = PatientZoneStatus.fromInt(
      ((json['zoneStatus'] ?? json['zone_status']) as num?)?.toInt(),
    );
    if (zoneStatus == null) {
      final legacyOutside =
          json['isCurrentlyOutside'] ?? json['is_currently_outside'];
      if (legacyOutside is bool) {
        zoneStatus = legacyOutside
            ? PatientZoneStatus.outsideSafeZone
            : PatientZoneStatus.insideSafeZone;
      }
    }

    final rawLastSeen = json['lastSeenAt'] ?? json['last_seen_at'];
    final lastSeenAt = rawLastSeen != null
        ? DateTime.tryParse(rawLastSeen.toString())?.toLocal()
        : null;

    final rawLatestAlert = json['latestAlert'];
    AlertModel? latestAlert;
    if (rawLatestAlert is Map<String, dynamic>) {
      latestAlert = AlertModel.fromJson(rawLatestAlert);
    } else if (rawLatestAlert is Map) {
      latestAlert = AlertModel.fromJson(
        Map<String, dynamic>.from(rawLatestAlert),
      );
    }

    final rawUpcomingMeds = json['upcomingMeds'];
    final upcomingMeds = rawUpcomingMeds is List
        ? rawUpcomingMeds
            .whereType<Map>()
            .map(
              (item) =>
                  MedicineLogModel.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList()
        : const <MedicineLogModel>[];

    return DashboardSummaryModel(
      patientId: (json['patientId'] ?? json['patient_id'] ?? '').toString(),
      patientName: (json['patientName'] ?? json['patient_name'])?.toString(),
      profilePhotoUrl: profilePhotoUrl,
      lastLatitude: (json['lastLatitude'] as num?)?.toDouble(),
      lastLongitude: (json['lastLongitude'] as num?)?.toDouble(),
      zoneStatus: zoneStatus,
      lastSeenAt: lastSeenAt,
      batteryLevel: (json['batteryLevel'] as num?)?.toInt(),
      isCharging: json['isCharging'] as bool?,
      unreadAlertCount:
          (json['unreadAlertCount'] ?? json['unread_alert_count'] ?? 0 as num)
              .toInt(),
      latestAlert: latestAlert,
      medsTakenToday:
          (json['medsTakenToday'] ?? json['meds_taken_today'] ?? 0 as num)
              .toInt(),
      totalMedsToday:
          (json['totalMedsToday'] ?? json['total_meds_today'] ?? 0 as num)
              .toInt(),
      upcomingMeds: upcomingMeds,
      currentUserIsAdmin: json['currentUserIsAdmin'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      'profilePhotoUrl': profilePhotoUrl,
      'lastLatitude': lastLatitude,
      'lastLongitude': lastLongitude,
      'zoneStatus': zoneStatus?.toInt(),
      'lastSeenAt': lastSeenAt?.toUtc().toIso8601String(),
      'batteryLevel': batteryLevel,
      'isCharging': isCharging,
      'unreadAlertCount': unreadAlertCount,
      'latestAlert': latestAlert is AlertModel
          ? (latestAlert as AlertModel).toJson()
          : null,
      'medsTakenToday': medsTakenToday,
      'totalMedsToday': totalMedsToday,
      'upcomingMeds': upcomingMeds
          .whereType<MedicineLogModel>()
          .map((m) => m.toJson())
          .toList(),
      'currentUserIsAdmin': currentUserIsAdmin,
    };
  }
}
