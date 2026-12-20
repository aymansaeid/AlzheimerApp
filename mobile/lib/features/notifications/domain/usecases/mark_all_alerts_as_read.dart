import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/alert_repository.dart';

@lazySingleton
class MarkAllAlertsAsRead {
  final AlertRepository repository;

  MarkAllAlertsAsRead(this.repository);

  Future<Either<Failure, int>> call(String patientId) {
    return repository.markAllAlertsAsRead(patientId);
  }
}
