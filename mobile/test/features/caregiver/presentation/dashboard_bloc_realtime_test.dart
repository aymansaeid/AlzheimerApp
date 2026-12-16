import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/errors/failures.dart';
import 'package:mobile/features/care_network/domain/repositories/care_network_repository.dart';
import 'package:mobile/features/caregiver/domain/entities/dashboard_summary.dart';
import 'package:mobile/features/caregiver/domain/entities/followed_patient.dart';
import 'package:mobile/features/caregiver/domain/repositories/dashboard_repository.dart';
import 'package:mobile/features/caregiver/domain/usecases/get_dashboard_summary.dart';
import 'package:mobile/features/caregiver/domain/usecases/get_followed_patients.dart';
import 'package:mobile/features/caregiver/presentation/bloc/dashboard_bloc.dart';
import 'package:mobile/features/map_viewer/data/datasources/location_hub_data_source.dart';
import 'package:mobile/features/medication/domain/repositories/medicine_repository.dart';
import 'package:mobile/features/notifications/domain/entities/notification_payload.dart';
import 'package:mobile/features/notifications/domain/repositories/alert_repository.dart';
import 'package:mobile/features/notifications/service/notification_service.dart';
import 'package:mobile/features/onboarding/domain/repositories/follower_repository.dart';

class _FakeGetFollowedPatients extends Fake implements GetFollowedPatients {
  final List<FollowedPatient> patients;
  _FakeGetFollowedPatients(this.patients);

  @override
  Future<Either<Failure, List<FollowedPatient>>> call() async =>
      Right(patients);
}

class _FakeGetDashboardSummary extends Fake implements GetDashboardSummary {
  final DashboardSummary summary;
  _FakeGetDashboardSummary(this.summary);

  @override
  Future<Either<Failure, DashboardSummary>> call(String patientId) async =>
      Right(summary);
}

class _FakeDashboardRepository extends Fake implements DashboardRepository {
  String? savedId;

  @override
  Future<String?> getLastSelectedPatientId() async => savedId;

  @override
  Future<void> saveLastSelectedPatientId(String patientId) async {
    savedId = patientId;
  }
}

class _FakeCareNetworkRepository extends Fake implements CareNetworkRepository {
  @override
  Stream<void> get onNetworkChanged => const Stream.empty();

  @override
  Stream<String> get onAdminTransferred => const Stream.empty();
}

class _FakeFollowerRepository extends Fake implements FollowerRepository {
  @override
  Stream<void> get onInviteAccepted => const Stream.empty();
}

class _FakeMedicineRepository extends Fake implements MedicineRepository {
  @override
  Stream<void> get onMedicinesChanged => const Stream.empty();
}

class _FakeAlertRepository extends Fake implements AlertRepository {
  @override
  Stream<String> get onAlertsChanged => const Stream.empty();
}

class _FakeNotificationService extends Fake implements NotificationService {
  @override
  Stream<NotificationPayload> get onCareTeamEvent => const Stream.empty();

  @override
  Stream<NotificationPayload> get onAlertReceived => const Stream.empty();

  @override
  Stream<NotificationPayload> get onLocationStatusUpdated =>
      const Stream.empty();
}

class _SpyLocationHubDataSource extends Fake implements LocationHubDataSource {
  final List<List<String>> connectCalls = [];

  @override
  Stream<Map<String, dynamic>> get locationUpdates => const Stream.empty();

  @override
  Future<void> connectAndSubscribe(Iterable<String> patientIds) async {
    connectCalls.add(patientIds.toList());
  }
}

void main() {
  final patient = FollowedPatient(
    patientId: 'p1',
    fullName: 'Hasta 1',
    isPrimaryAdmin: true,
    joinedAt: DateTime(2026, 12, 1),
  );
  const summary = DashboardSummary(
    patientId: 'p1',
    patientName: 'Hasta 1',
    medsTakenToday: 1,
    totalMedsToday: 2,
    unreadAlertCount: 0,
    upcomingMeds: [],
    currentUserIsAdmin: true,
  );

  DashboardBloc createBloc(_SpyLocationHubDataSource spyHub) {
    return DashboardBloc(
      getFollowedPatients: _FakeGetFollowedPatients([patient]),
      getDashboardSummary: _FakeGetDashboardSummary(summary),
      dashboardRepository: _FakeDashboardRepository(),
      careNetworkRepository: _FakeCareNetworkRepository(),
      followerRepository: _FakeFollowerRepository(),
      medicineRepository: _FakeMedicineRepository(),
      alertRepository: _FakeAlertRepository(),
      notificationService: _FakeNotificationService(),
      locationHubDataSource: spyHub,
    );
  }

  test('SetDashboardRealtimeActive gates SignalR connectAndSubscribe calls', () async {
    final spyHub = _SpyLocationHubDataSource();
    final bloc = createBloc(spyHub);

    bloc.add(const SetDashboardRealtimeActive(false));
    bloc.add(const LoadDashboard('p1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(bloc.state, isA<DashboardLoaded>());
    expect(spyHub.connectCalls, isEmpty);

    bloc.add(const SetDashboardRealtimeActive(true));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(spyHub.connectCalls, [
      ['p1'],
    ]);

    await bloc.close();
  });
}
