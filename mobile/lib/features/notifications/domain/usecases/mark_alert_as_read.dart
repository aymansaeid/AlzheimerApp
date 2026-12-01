import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/alert_repository.dart';

@lazySingleton
class MarkAlertAsRead {
  final AlertRepository repository;

  MarkAlertAsRead(this.repository);

  Future<Either<Failure, Unit>> call(String alertId) {
    return repository.markAlertAsRead(alertId);
  }
}
