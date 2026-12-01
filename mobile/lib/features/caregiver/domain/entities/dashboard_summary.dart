import 'package:equatable/equatable.dart';

class DashboardSummary extends Equatable {
  final String patientId;
  final String? patientName;
  final int medsTakenToday;
  final int totalMedsToday;
  final int unreadAlertCount;
  final double? lastLatitude;
  final double? lastLongitude;
  final bool? isCurrentlyOutside;
  final int? batteryLevel;
  final bool? isCharging;

  const DashboardSummary({
    required this.patientId,
    this.patientName,
    required this.medsTakenToday,
    required this.totalMedsToday,
    required this.unreadAlertCount,
    this.lastLatitude,
    this.lastLongitude,
    this.isCurrentlyOutside,
    this.batteryLevel,
    this.isCharging,
  });

  bool get isPatientSafe => !(isCurrentlyOutside ?? false);

  DashboardSummary copyWith({
    String? patientId,
    String? patientName,
    int? medsTakenToday,
    int? totalMedsToday,
    int? unreadAlertCount,
    double? lastLatitude,
    double? lastLongitude,
    bool? isCurrentlyOutside,
    int? batteryLevel,
    bool? isCharging,
  }) {
    return DashboardSummary(
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      medsTakenToday: medsTakenToday ?? this.medsTakenToday,
      totalMedsToday: totalMedsToday ?? this.totalMedsToday,
      unreadAlertCount: unreadAlertCount ?? this.unreadAlertCount,
      lastLatitude: lastLatitude ?? this.lastLatitude,
      lastLongitude: lastLongitude ?? this.lastLongitude,
      isCurrentlyOutside: isCurrentlyOutside ?? this.isCurrentlyOutside,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      isCharging: isCharging ?? this.isCharging,
    );
  }

  @override
  List<Object?> get props => [
        patientId,
        patientName,
        medsTakenToday,
        totalMedsToday,
        unreadAlertCount,
        lastLatitude,
        lastLongitude,
        isCurrentlyOutside,
        batteryLevel,
        isCharging,
      ];
}
