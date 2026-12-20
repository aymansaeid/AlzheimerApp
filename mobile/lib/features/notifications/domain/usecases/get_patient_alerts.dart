import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/failures.dart';
import '../entities/alert_entity.dart';
import '../repositories/alert_repository.dart';

@lazySingleton
class GetPatientAlerts {
  final AlertRepository repository;

  GetPatientAlerts(this.repository);

  Future<Either<Failure, List<AlertEntity>>> call(String patientId) {
    return repository.getPatientAlerts(patientId);
  }
}
