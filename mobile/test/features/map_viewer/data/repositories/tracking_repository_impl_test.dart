import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/features/location_tracking/data/services/location_permission_service.dart';
import 'package:mobile/features/map_viewer/data/datasources/location_hub_data_source.dart';
import 'package:mobile/features/map_viewer/data/datasources/tracking_remote_data_source.dart';
import 'package:mobile/features/map_viewer/data/models/safe_zone_model.dart';
import 'package:mobile/features/map_viewer/data/models/tracked_patient_model.dart';
import 'package:mobile/features/map_viewer/data/repositories/tracking_repository_impl.dart';
import 'package:mobile/features/map_viewer/domain/entities/patient_entity.dart';

class _FakeTrackingRemoteDataSource implements TrackingRemoteDataSource {
  List<TrackedPatientModel> initialPatients = const [];

  @override
  Future<List<TrackedPatientModel>> getLatestPatients() async => initialPatients;

  @override
  Future<List<SafeZoneModel>> getPatientSafeZones(String patientId) async =>
      const [];

  @override
  Future<SafeZoneModel> createSafeZone({
    required String patientId,
    required SafeZoneModel safeZone,
  }) async =>
      safeZone;

  @override
  Future<void> updateSafeZone({
    required String safeZoneId,
    required SafeZoneModel safeZone,
  }) async {}

  @override
  Future<void> deleteSafeZone(String safeZoneId) async {}
}

class _FakeLocationHubDataSource implements LocationHubDataSource {
  final StreamController<Map<String, dynamic>> locationController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> safeZonesController =
      StreamController<Map<String, dynamic>>.broadcast();

  bool disconnected = false;
  int connectCalls = 0;
  int disconnectCalls = 0;

  @override
  Stream<Map<String, dynamic>> get locationUpdates => locationController.stream;

  @override
  Stream<Map<String, dynamic>> get safeZonesUpdates =>
      safeZonesController.stream;

  @override
  Future<void> connectAndSubscribe(Iterable<String> patientIds) async {
    connectCalls++;
  }

  @override
  Future<void> disconnect() async {
    disconnected = true;
    disconnectCalls++;
  }

  Future<void> dispose() async {
    await locationController.close();
    await safeZonesController.close();
  }
}

class _FakeLocationPermissionService extends LocationPermissionService {}

void main() {
  late _FakeTrackingRemoteDataSource remoteDataSource;
  late _FakeLocationHubDataSource hubDataSource;
  late _FakeLocationPermissionService permissionService;
  late TrackingRepositoryImpl repository;

  const patientLocation = LatLng(41.0082, 28.9784);

  setUp(() {
    remoteDataSource = _FakeTrackingRemoteDataSource()
      ..initialPatients = [
        const TrackedPatientModel(
          id: 'patient-1',
          name: 'Ahmet Yılmaz',
          currentLocation: patientLocation,
          isOutOfSafeZone: false,
          safeZones: [
            SafeZoneModel(
              id: 'zone-old',
              name: 'Eski Ev',
              center: patientLocation,
              radiusInMeters: 200,
            ),
          ],
        ),
      ];
    hubDataSource = _FakeLocationHubDataSource();
    permissionService = _FakeLocationPermissionService();
    repository = TrackingRepositoryImpl(
      remoteDataSource,
      hubDataSource,
      permissionService,
    );
  });

  tearDown(() async {
    await repository.disconnectRealtime();
    await hubDataSource.dispose();
  });

  test(
    'SafeZonesUpdated replaces safeZones, handles Map<dynamic, dynamic>, filters inactive zones, and recalculates isOutOfSafeZone',
    () async {
      final emitted = <List<PatientEntity>>[];
      final sub = repository.watchPatients().listen(emitted.add);

      await repository.loadInitialPatientsAndConnectHub();
      await Future<void>.delayed(Duration.zero);

      // Patient is at (41.0082, 28.9784); zone-far is ~5 km away -> outside.
      hubDataSource.safeZonesController.add({
        'patientId': 'patient-1',
        'safeZones': [
          <dynamic, dynamic>{
            'id': 'zone-far',
            'name': 'Park',
            'centerLat': 41.05,
            'centerLng': 29.02,
            'radiusMeters': 150,
            'isActive': true,
          },
          <dynamic, dynamic>{
            'id': 'zone-inactive',
            'name': 'Pasif Alan',
            'centerLat': 41.0082,
            'centerLng': 28.9784,
            'radiusMeters': 500,
            'isActive': false,
          },
        ],
      });
      await Future<void>.delayed(Duration.zero);

      expect(emitted.last.single.safeZones.length, 1);
      expect(emitted.last.single.safeZones.single.id, 'zone-far');
      expect(emitted.last.single.isOutOfSafeZone, isTrue);

      // Now update with a zone containing the patient's location -> inside.
      hubDataSource.safeZonesController.add({
        'patientId': 'patient-1',
        'safeZones': [
          <dynamic, dynamic>{
            'id': 'zone-home',
            'name': 'Ev',
            'centerLat': 41.0082,
            'centerLng': 28.9784,
            'radiusMeters': 250,
            'isActive': true,
          },
        ],
      });
      await Future<void>.delayed(Duration.zero);

      expect(emitted.last.single.safeZones.length, 1);
      expect(emitted.last.single.safeZones.single.id, 'zone-home');
      expect(emitted.last.single.isOutOfSafeZone, isFalse);

      await sub.cancel();
    },
  );

  test(
    'SafeZonesUpdated with empty safeZones clears zones and sets isOutOfSafeZone to false',
    () async {
      final emitted = <List<PatientEntity>>[];
      final sub = repository.watchPatients().listen(emitted.add);

      await repository.loadInitialPatientsAndConnectHub();
      await Future<void>.delayed(Duration.zero);

      // First put patient outside a distant zone.
      hubDataSource.safeZonesController.add({
        'patientId': 'patient-1',
        'safeZones': [
          {
            'id': 'zone-far',
            'name': 'Uzak',
            'centerLat': 41.05,
            'centerLng': 29.02,
            'radiusMeters': 100,
            'isActive': true,
          },
        ],
      });
      await Future<void>.delayed(Duration.zero);
      expect(emitted.last.single.isOutOfSafeZone, isTrue);

      // Now clear all safe zones.
      hubDataSource.safeZonesController.add({
        'patientId': 'patient-1',
        'safeZones': const <Map<String, dynamic>>[],
      });
      await Future<void>.delayed(Duration.zero);

      expect(emitted.last.single.safeZones, isEmpty);
      expect(emitted.last.single.isOutOfSafeZone, isFalse);

      await sub.cancel();
    },
  );

  test(
    'SafeZonesUpdated safely ignores malformed zone items and unknown patientId',
    () async {
      final emitted = <List<PatientEntity>>[];
      final sub = repository.watchPatients().listen(emitted.add);

      await repository.loadInitialPatientsAndConnectHub();
      await Future<void>.delayed(Duration.zero);
      final countAfterLoad = emitted.length;

      // Unknown patientId should not emit.
      hubDataSource.safeZonesController.add({
        'patientId': 'unknown-patient',
        'safeZones': [
          {
            'id': 'zone-1',
            'name': 'Ev',
            'centerLat': 41.0,
            'centerLng': 29.0,
            'radiusMeters': 100,
            'isActive': true,
          },
        ],
      });
      await Future<void>.delayed(Duration.zero);
      expect(emitted.length, countAfterLoad);

      // Malformed item is skipped while valid item is still kept.
      hubDataSource.safeZonesController.add({
        'patientId': 'patient-1',
        'safeZones': [
          {'id': 'broken-zone', 'centerLat': 'not-a-number'},
          {
            'id': 'zone-valid',
            'name': 'Ev',
            'centerLat': 41.0082,
            'centerLng': 28.9784,
            'radiusMeters': 300,
            'isActive': true,
          },
        ],
      });
      await Future<void>.delayed(Duration.zero);

      expect(emitted.length, countAfterLoad + 1);
      expect(emitted.last.single.safeZones.map((z) => z.id), ['zone-valid']);

      await sub.cancel();
    },
  );

  test(
    'disconnectRealtime cancels SafeZonesUpdated subscription so later events do not mutate state',
    () async {
      final emitted = <List<PatientEntity>>[];
      final sub = repository.watchPatients().listen(emitted.add);

      await repository.loadInitialPatientsAndConnectHub();
      await Future<void>.delayed(Duration.zero);
      final countBeforeDisconnect = emitted.length;

      await repository.disconnectRealtime();
      expect(hubDataSource.disconnected, isTrue);

      hubDataSource.safeZonesController.add({
        'patientId': 'patient-1',
        'safeZones': const <Map<String, dynamic>>[],
      });
      await Future<void>.delayed(Duration.zero);

      expect(emitted.length, countBeforeDisconnect);

      await sub.cancel();
    },
  );

  test(
    'loadInitialPatientsAndConnectHub with empty patients disconnects hub and does not call connectAndSubscribe',
    () async {
      remoteDataSource.initialPatients = const [];

      final result = await repository.loadInitialPatientsAndConnectHub();

      expect(result.isRight(), isTrue);
      expect(hubDataSource.connectCalls, 0);
      expect(hubDataSource.disconnectCalls, 1);
    },
  );

  test(
    'disconnectRealtime(clearCache: true) clears cached patients while clearCache: false preserves them',
    () async {
      await repository.loadInitialPatientsAndConnectHub();

      await repository.disconnectRealtime(clearCache: false);
      final preserved = await repository.watchPatients().first;
      expect(preserved.length, 1);

      await repository.disconnectRealtime(clearCache: true);
      final afterClear = <List<PatientEntity>>[];
      final sub = repository.watchPatients().listen(afterClear.add);
      await Future<void>.delayed(Duration.zero);

      expect(afterClear, isEmpty);
      await sub.cancel();
    },
  );
}
