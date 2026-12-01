import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/errors/failures.dart';
import 'package:mobile/features/notifications/domain/entities/alert_entity.dart';
import 'package:mobile/features/notifications/domain/entities/notification_payload.dart';
import 'package:mobile/features/notifications/domain/repositories/alert_repository.dart';
import 'package:mobile/features/notifications/domain/usecases/delete_alert.dart';
import 'package:mobile/features/notifications/domain/usecases/delete_all_alerts.dart';
import 'package:mobile/features/notifications/domain/usecases/get_patient_alerts.dart';
import 'package:mobile/features/notifications/domain/usecases/mark_alert_as_read.dart';
import 'package:mobile/features/notifications/domain/usecases/mark_all_alerts_as_read.dart';
import 'package:mobile/features/notifications/presentation/bloc/alert_bloc.dart';
import 'package:mobile/features/notifications/service/notification_service.dart';

class _FakeAlertRepository implements AlertRepository {
  Either<Failure, List<AlertEntity>> getPatientAlertsResult = const Right([]);
  Either<Failure, Unit> deleteAlertResult = const Right(unit);
  Either<Failure, int> deleteAllAlertsResult = const Right(0);
  Completer<Either<Failure, Unit>>? deleteAlertCompleter;

  final List<String> deletedAlertIds = [];
  final List<String> deletedAllPatientIds = [];

  @override
  Stream<String> get onAlertsChanged => const Stream.empty();

  @override
  Future<Either<Failure, List<AlertEntity>>> getPatientAlerts(
    String patientId,
  ) async => getPatientAlertsResult;

  @override
  Future<Either<Failure, Unit>> markAlertAsRead(String alertId) async =>
      const Right(unit);

  @override
  Future<Either<Failure, int>> markAllAlertsAsRead(String patientId) async =>
      const Right(0);

  @override
  Future<Either<Failure, Unit>> deleteAlert(String alertId) async {
    deletedAlertIds.add(alertId);
    if (deleteAlertCompleter != null) {
      return deleteAlertCompleter!.future;
    }
    return deleteAlertResult;
  }

  @override
  Future<Either<Failure, int>> deleteAllAlerts(String patientId) async {
    deletedAllPatientIds.add(patientId);
    return deleteAllAlertsResult;
  }

  @override
  Future<Either<Failure, Unit>> triggerEmergencyAlert({
    double? latitude,
    double? longitude,
    String? message,
  }) async => const Right(unit);
}

class _FakeNotificationService extends Fake implements NotificationService {
  @override
  Stream<NotificationPayload> get onAlertReceived => const Stream.empty();
}

void main() {
  late _FakeAlertRepository repository;
  late _FakeNotificationService notificationService;
  late AlertBloc bloc;

  final alert1 = AlertEntity(
    id: 'a1',
    patientId: 'p1',
    alertType: 0,
    message: 'Güvenli bölge dışına çıkıldı',
    isRead: false,
    sentAt: DateTime(2026, 12, 1, 10, 0),
  );

  final alert2 = AlertEntity(
    id: 'a2',
    patientId: 'p1',
    alertType: 2,
    message: 'İlaç saati kaçırıldı',
    isRead: true,
    sentAt: DateTime(2026, 12, 1, 9, 0),
  );

  setUp(() {
    repository = _FakeAlertRepository();
    notificationService = _FakeNotificationService();
    bloc = AlertBloc(
      getPatientAlerts: GetPatientAlerts(repository),
      markAlertAsRead: MarkAlertAsRead(repository),
      markAllAlertsAsRead: MarkAllAlertsAsRead(repository),
      deleteAlert: DeleteAlert(repository),
      deleteAllAlerts: DeleteAllAlerts(repository),
      notificationService: notificationService,
    );
  });

  tearDown(() async {
    await bloc.close();
  });

  Future<void> loadAlerts() async {
    repository.getPatientAlertsResult = Right([alert1, alert2]);
    bloc.add(const LoadPatientAlerts('p1'));
    await expectLater(
      bloc.stream,
      emitsThrough(isA<AlertLoaded>()),
    );
  }

  group('DeleteAlertRequested', () {
    test('optimistically removes alert and keeps it removed on success', () async {
      await loadAlerts();
      repository.deleteAlertCompleter = Completer<Either<Failure, Unit>>();

      bloc.add(const DeleteAlertRequested('a1'));
      await pumpEventQueue();

      final midState = bloc.state as AlertLoaded;
      expect(midState.alerts.map((a) => a.id), ['a2']);
      expect(midState.deletingIds, {'a1'});

      repository.deleteAlertCompleter!.complete(const Right(unit));
      await pumpEventQueue();

      final endState = bloc.state as AlertLoaded;
      expect(endState.alerts.map((a) => a.id), ['a2']);
      expect(endState.deletingIds, isEmpty);
      expect(endState.actionError, isNull);
      expect(repository.deletedAlertIds, ['a1']);
    });

    test('restores alert and sets actionError when delete fails', () async {
      await loadAlerts();
      repository.deleteAlertResult = const Left(ServerFailure('Silme başarısız'));

      bloc.add(const DeleteAlertRequested('a1'));
      await pumpEventQueue();

      final endState = bloc.state as AlertLoaded;
      expect(endState.alerts.map((a) => a.id), ['a1', 'a2']);
      expect(endState.deletingIds, isEmpty);
      expect(endState.actionError, 'Silme başarısız');
    });
  });

  group('DeleteAllAlertsRequested', () {
    test('clears all alerts on success', () async {
      await loadAlerts();
      repository.deleteAllAlertsResult = const Right(2);

      bloc.add(const DeleteAllAlertsRequested('p1'));
      await pumpEventQueue();

      final endState = bloc.state as AlertLoaded;
      expect(endState.alerts, isEmpty);
      expect(endState.isDeletingAll, isFalse);
      expect(endState.actionError, isNull);
      expect(repository.deletedAllPatientIds, ['p1']);
    });

    test('keeps alerts and sets actionError when delete all fails', () async {
      await loadAlerts();
      repository.deleteAllAlertsResult =
          const Left(ServerFailure('Toplu silme başarısız'));

      bloc.add(const DeleteAllAlertsRequested('p1'));
      await pumpEventQueue();

      final endState = bloc.state as AlertLoaded;
      expect(endState.alerts.map((a) => a.id), ['a1', 'a2']);
      expect(endState.isDeletingAll, isFalse);
      expect(endState.actionError, 'Toplu silme başarısız');
    });
  });
}
