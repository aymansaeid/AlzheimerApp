import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/alert_entity.dart';

abstract class AlertRepository {
  Future<Either<Failure, List<AlertEntity>>> getPatientAlerts(String patientId);
  Future<Either<Failure, Unit>> markAlertAsRead(String alertId);
  Future<Either<Failure, int>> markAllAlertsAsRead(String patientId);
  Stream<String> get onAlertsChanged;
}
