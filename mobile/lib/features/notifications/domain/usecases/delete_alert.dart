import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/alert_repository.dart';

@lazySingleton
class DeleteAlert {
  final AlertRepository repository;

  DeleteAlert(this.repository);

  Future<Either<Failure, void>> call(String alertId) {
    return repository.deleteAlert(alertId);
  }
}
