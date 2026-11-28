import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/alert_repository.dart';

@lazySingleton
class MarkAllAlertsAsRead {
  final AlertRepository repository;

  MarkAllAlertsAsRead(this.repository);

  Future<Either<Failure, List<String>>> call(List<String> alertIds) {
    return repository.markAllAlertsAsRead(alertIds);
  }
}
