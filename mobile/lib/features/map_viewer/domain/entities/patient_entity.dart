import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

import 'safe_zone_entity.dart';

class PatientEntity extends Equatable {
  final String id;
  final String name;
  final String? profilePhotoUrl;
  final String? phoneNumber;
  final LatLng? currentLocation;
  final DateTime? lastUpdatedAt;
  final int? batteryLevel;
  final bool isCharging;
  final bool isOutOfSafeZone;
  final List<SafeZoneEntity> safeZones;

  const PatientEntity({
    required this.id,
    required this.name,
    this.profilePhotoUrl,
    this.phoneNumber,
    this.currentLocation,
    this.lastUpdatedAt,
    this.batteryLevel,
    this.isCharging = false,
    this.isOutOfSafeZone = false,
    this.safeZones = const [],
  });

  bool get hasSafeZones => safeZones.isNotEmpty;

  PatientEntity copyWith({
    String? id,
    String? name,
    String? profilePhotoUrl,
    String? phoneNumber,
    LatLng? currentLocation,
    bool clearCurrentLocation = false,
    DateTime? lastUpdatedAt,
    int? batteryLevel,
    bool? isCharging,
    bool? isOutOfSafeZone,
    List<SafeZoneEntity>? safeZones,
  }) {
    return PatientEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      currentLocation: clearCurrentLocation
          ? null
          : (currentLocation ?? this.currentLocation),
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      isCharging: isCharging ?? this.isCharging,
      isOutOfSafeZone: isOutOfSafeZone ?? this.isOutOfSafeZone,
      safeZones: safeZones ?? this.safeZones,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    profilePhotoUrl,
    phoneNumber,
    currentLocation,
    lastUpdatedAt,
    batteryLevel,
    isCharging,
    isOutOfSafeZone,
    safeZones,
  ];
}
