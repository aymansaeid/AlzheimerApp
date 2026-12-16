import 'package:fpdart/fpdart.dart';
import '../../../../core/errors/failures.dart';
import '../entities/alert_entity.dart';

abstract class AlertRepository {
  Future<Either<Failure, List<AlertEntity>>> getPatientAlerts(String patientId);
  Future<Either<Failure, void>> markAlertAsRead(String alertId);
  Future<Either<Failure, int>> markAllAlertsAsRead(String patientId);
  Future<Either<Failure, void>> deleteAlert(String alertId);
  Future<Either<Failure, int>> deleteAllAlerts(String patientId);
  Future<Either<Failure, void>> triggerEmergencyAlert({
    double? latitude,
    double? longitude,
    String? message,
  });
  Stream<String> get onAlertsChanged;
}
