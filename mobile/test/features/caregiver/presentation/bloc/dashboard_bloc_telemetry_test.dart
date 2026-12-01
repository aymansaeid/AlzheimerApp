import 'dart:async';

import 'package:dartz/dartz.dart' as dartz;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart' as fpdart;
import 'package:mobile/core/errors/failures.dart';
import 'package:mobile/features/care_network/domain/entities/care_team_member.dart';
import 'package:mobile/features/care_network/domain/repositories/care_network_repository.dart';
import 'package:mobile/features/caregiver/domain/entities/dashboard_summary.dart';
import 'package:mobile/features/caregiver/domain/entities/followed_patient.dart';
import 'package:mobile/features/caregiver/domain/repositories/dashboard_repository.dart';
import 'package:mobile/features/caregiver/domain/usecases/get_dashboard_summary.dart';
import 'package:mobile/features/caregiver/domain/usecases/get_followed_patients.dart';
import 'package:mobile/features/caregiver/presentation/bloc/dashboard_bloc.dart';
import 'package:mobile/features/map_viewer/data/datasources/location_hub_data_source.dart';
import 'package:mobile/features/medication/domain/entities/medicine.dart';
import 'package:mobile/features/medication/domain/repositories/medicine_repository.dart';
import 'package:mobile/features/notifications/data/datasources/notification_local_data_source.dart';
import 'package:mobile/features/notifications/domain/entities/alert_entity.dart';
import 'package:mobile/features/notifications/domain/repositories/alert_repository.dart';
import 'package:mobile/features/notifications/domain/repository/notification_repository.dart';
import 'package:mobile/features/notifications/service/notification_service.dart';
import 'package:mobile/features/onboarding/domain/entities/invite_response.dart';
import 'package:mobile/features/onboarding/domain/repositories/follower_repository.dart';

class _FakeDashboardRepository implements DashboardRepository {
  int summaryFetchCount = 0;
  int myPatientsFetchCount = 0;

  @override
  Future<dartz.Either<Failure, DashboardSummary>> getPatientDashboardSummary(
    String patientId,
  ) async {
    summaryFetchCount++;
    return dartz.Right(
      DashboardSummary(
        patientId: patientId,
        patientName: 'Hasta 1',
        medsTakenToday: 1,
        totalMedsToday: 2,
        unreadAlertCount: 0,
        lastLatitude: 41.0,
        lastLongitude: 29.0,
        isCurrentlyOutside: false,
        batteryLevel: 80,
        isCharging: false,
      ),
    );
  }

  @override
  Future<dartz.Either<Failure, List<FollowedPatient>>> getMyPatients() async {
    myPatientsFetchCount++;
    return dartz.Right([
      FollowedPatient(
        patientId: 'patient-1',
        fullName: 'Hasta 1',
        isPrimaryAdmin: true,
        joinedAt: DateTime(2026, 1, 1),
      ),
    ]);
  }

  @override
  Future<String?> getLastSelectedPatientId() async => 'patient-1';

  @override
  Future<void> saveLastSelectedPatientId(String patientId) async {}

  @override
  Future<void> clearLastSelectedPatientId() async {}
}

class _FakeCareNetworkRepository implements CareNetworkRepository {
  final _networkController = StreamController<void>.broadcast();
  final _adminController = StreamController<String>.broadcast();

  @override
  Stream<void> get onNetworkChanged => _networkController.stream;

  @override
  Stream<String> get onAdminTransferred => _adminController.stream;

  @override
  Future<fpdart.Either<Failure, String>> generateInvite(String patientId) =>
      throw UnimplementedError();

  @override
  Future<fpdart.Either<Failure, List<CareTeamMember>>> getCareTeam(
    String patientId,
  ) =>
      throw UnimplementedError();

  @override
  Future<fpdart.Either<Failure, void>> leaveTeam(String patientId) =>
      throw UnimplementedError();

  @override
  Future<fpdart.Either<Failure, void>> removeTeamMember(
    String patientId,
    String followerId,
  ) =>
      throw UnimplementedError();

  @override
  Future<fpdart.Either<Failure, void>> transferAdminRights(
    String patientId,
    String newAdminId,
  ) =>
      throw UnimplementedError();

  Future<void> dispose() async {
    await _networkController.close();
    await _adminController.close();
  }
}

class _FakeFollowerRepository implements FollowerRepository {
  final _inviteController = StreamController<void>.broadcast();

  @override
  Stream<void> get onInviteAccepted => _inviteController.stream;

  @override
  Future<fpdart.Either<Failure, bool>> acceptInvite(
    String inviteCode,
    String relationship,
  ) =>
      throw UnimplementedError();

  @override
  Future<fpdart.Either<Failure, bool>> checkHasAdmin(String patientId) =>
      throw UnimplementedError();

  @override
  Future<fpdart.Either<Failure, InviteResponse>> generateInvite(
    String patientId,
    bool isPrimary,
  ) =>
      throw UnimplementedError();

  Future<void> dispose() async {
    await _inviteController.close();
  }
}

class _FakeMedicineRepository implements MedicineRepository {
  final _medicinesController = StreamController<void>.broadcast();

  @override
  Stream<void> get onMedicinesChanged => _medicinesController.stream;

  @override
  Future<dartz.Either<Failure, Medicine>> addMedicine(Medicine medicine) =>
      throw UnimplementedError();

  @override
  Future<dartz.Either<Failure, void>> deleteMedicine(String id) =>
      throw UnimplementedError();

  @override
  Future<dartz.Either<Failure, Medicine>> getMedicineById(String id) =>
      throw UnimplementedError();

  @override
  Future<dartz.Either<Failure, List<Medicine>>> getMedicines(
    String patientId,
  ) =>
      throw UnimplementedError();

  @override
  Future<dartz.Either<Failure, Medicine>> updateMedicine(Medicine medicine) =>
      throw UnimplementedError();

  Future<void> dispose() async {
    await _medicinesController.close();
  }
}

class _FakeAlertRepository implements AlertRepository {
  final _alertsController = StreamController<String>.broadcast();

  @override
  Stream<String> get onAlertsChanged => _alertsController.stream;

  @override
  Future<dartz.Either<Failure, dartz.Unit>> deleteAlert(String alertId) =>
      throw UnimplementedError();

  @override
  Future<dartz.Either<Failure, int>> deleteAllAlerts(String patientId) =>
      throw UnimplementedError();

  @override
  Future<dartz.Either<Failure, List<AlertEntity>>> getPatientAlerts(
    String patientId,
  ) =>
      throw UnimplementedError();

  @override
  Future<dartz.Either<Failure, dartz.Unit>> markAlertAsRead(String alertId) =>
      throw UnimplementedError();

  @override
  Future<dartz.Either<Failure, int>> markAllAlertsAsRead(String patientId) =>
      throw UnimplementedError();

  @override
  Future<dartz.Either<Failure, dartz.Unit>> triggerEmergencyAlert({
    double? latitude,
    double? longitude,
    String? message,
  }) =>
      throw UnimplementedError();

  Future<void> dispose() async {
    await _alertsController.close();
  }
}

class _FakeNotificationRepository implements NotificationRepository {
  @override
  Future<void> cancelAllLocalNotifications() async {}

  @override
  Future<void> cancelAllMedicationReminders() async {}

  @override
  Future<void> cancelMedicationReminders(String medicineId) async {}

  @override
  Future<bool> checkPermissionStatus() async => true;

  @override
  Future<void> configureForegroundPresentation() async {}

  @override
  Future<void> deleteDeviceToken() async {}

  @override
  Future<String?> getDeviceToken() async => null;

  @override
  Future<String?> getInitialLocalNotificationPayload() async => null;

  @override
  Future<RemoteMessage?> getInitialRemoteMessage() async => null;

  @override
  Future<bool> isPermissionPermanentlyDenied() async => false;

  @override
  Stream<RemoteMessage> get onForegroundMessage => const Stream.empty();

  @override
  Stream<String> get onLocalNotificationTap => const Stream.empty();

  @override
  Stream<RemoteMessage> get onMessageOpenedApp => const Stream.empty();

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Future<bool> openNotificationSettings() async => true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    LocalNotificationChannel channel = LocalNotificationChannel.general,
  }) async {}

  @override
  Future<void> syncMedicationReminders(List<Medicine> medications) async {}
}

class _FakeLocationHubDataSource implements LocationHubDataSource {
  final StreamController<Map<String, dynamic>> locationController =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> safeZonesController =
      StreamController<Map<String, dynamic>>.broadcast();

  @override
  Stream<Map<String, dynamic>> get locationUpdates => locationController.stream;

  @override
  Stream<Map<String, dynamic>> get safeZonesUpdates =>
      safeZonesController.stream;

  @override
  Future<void> connectAndSubscribe(Iterable<String> patientIds) async {}

  @override
  Future<void> disconnect() async {}

  Future<void> dispose() async {
    await locationController.close();
    await safeZonesController.close();
  }
}

void main() {
  late _FakeDashboardRepository dashboardRepository;
  late _FakeCareNetworkRepository careNetworkRepository;
  late _FakeFollowerRepository followerRepository;
  late _FakeMedicineRepository medicineRepository;
  late _FakeAlertRepository alertRepository;
  late _FakeLocationHubDataSource locationHubDataSource;
  late DashboardBloc bloc;

  setUp(() {
    dashboardRepository = _FakeDashboardRepository();
    careNetworkRepository = _FakeCareNetworkRepository();
    followerRepository = _FakeFollowerRepository();
    medicineRepository = _FakeMedicineRepository();
    alertRepository = _FakeAlertRepository();
    locationHubDataSource = _FakeLocationHubDataSource();

    bloc = DashboardBloc(
      getFollowedPatients: GetFollowedPatients(dashboardRepository),
      getDashboardSummary: GetDashboardSummary(dashboardRepository),
      dashboardRepository: dashboardRepository,
      careNetworkRepository: careNetworkRepository,
      followerRepository: followerRepository,
      medicineRepository: medicineRepository,
      alertRepository: alertRepository,
      notificationService: NotificationService(
        _FakeNotificationRepository(),
        const FlutterSecureStorage(),
      ),
      locationHubDataSource: locationHubDataSource,
    );
  });

  tearDown(() async {
    await bloc.close();
    await careNetworkRepository.dispose();
    await followerRepository.dispose();
    await medicineRepository.dispose();
    await alertRepository.dispose();
    await locationHubDataSource.dispose();
  });

  test(
    'ReceiveLocationUpdate updates batteryLevel, isCharging, location, and isCurrentlyOutside without extra REST calls',
    () async {
      bloc.add(const LoadDashboard('patient-1'));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state, isA<DashboardLoaded>());
      expect(dashboardRepository.summaryFetchCount, 1);

      locationHubDataSource.locationController.add({
        'patientId': 'patient-1',
        'latitude': 41.05,
        'longitude': 29.02,
        'isOutsideZone': true,
        'batteryLevel': 42,
        'isCharging': true,
      });
      await Future<void>.delayed(Duration.zero);

      final loaded = bloc.state as DashboardLoaded;
      expect(loaded.summary.batteryLevel, 42);
      expect(loaded.summary.isCharging, isTrue);
      expect(loaded.summary.lastLatitude, 41.05);
      expect(loaded.summary.lastLongitude, 29.02);
      expect(loaded.summary.isCurrentlyOutside, isTrue);
      expect(dashboardRepository.summaryFetchCount, 1);
    },
  );

  test(
    'ReceiveLocationUpdate for another patientId does not mutate active DashboardLoaded.summary',
    () async {
      bloc.add(const LoadDashboard('patient-1'));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final initialLoaded = bloc.state as DashboardLoaded;

      locationHubDataSource.locationController.add({
        'patientId': 'patient-2',
        'latitude': 40.0,
        'longitude': 28.0,
        'isOutsideZone': true,
        'batteryLevel': 10,
        'isCharging': true,
      });
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state, equals(initialLoaded));
    },
  );

  test('DashboardBloc.close cancels locationUpdates subscription', () async {
    expect(locationHubDataSource.locationController.hasListener, isTrue);

    await bloc.close();

    expect(locationHubDataSource.locationController.hasListener, isFalse);
  });

  test(
    'RefreshDashboardIfStale(refreshPatientsIfFresh: true) refreshes only my-patients when fresh, and full LoadDashboard when stale',
    () async {
      bloc.add(const LoadDashboard('patient-1'));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(dashboardRepository.myPatientsFetchCount, 1);
      expect(dashboardRepository.summaryFetchCount, 1);

      // Fresh -> only RefreshFollowedPatients (1 myPatients, 0 extra summary)
      bloc.add(const RefreshDashboardIfStale(refreshPatientsIfFresh: true));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(dashboardRepository.myPatientsFetchCount, 2);
      expect(dashboardRepository.summaryFetchCount, 1);

      // Stale (staleDuration: Duration.zero) -> full LoadDashboard (1 myPatients + 1 summary)
      bloc.add(
        const RefreshDashboardIfStale(
          staleDuration: Duration.zero,
          refreshPatientsIfFresh: true,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(dashboardRepository.myPatientsFetchCount, 3);
      expect(dashboardRepository.summaryFetchCount, 2);
    },
  );
}
