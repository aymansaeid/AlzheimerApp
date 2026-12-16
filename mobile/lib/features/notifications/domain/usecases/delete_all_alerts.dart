import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/alert_repository.dart';

@lazySingleton
class DeleteAllAlerts {
  final AlertRepository repository;

  DeleteAllAlerts(this.repository);

  Future<Either<Failure, int>> call(String patientId) {
    return repository.deleteAllAlerts(patientId);
  }
}
