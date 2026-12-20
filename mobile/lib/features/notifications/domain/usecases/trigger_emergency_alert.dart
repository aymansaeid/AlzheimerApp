import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/alert_repository.dart';

@lazySingleton
class TriggerEmergencyAlert {
  final AlertRepository repository;

  TriggerEmergencyAlert(this.repository);

  Future<Either<Failure, void>> call({
    double? latitude,
    double? longitude,
    String? message,
  }) {
    return repository.triggerEmergencyAlert(
      latitude: latitude,
      longitude: longitude,
      message: message,
    );
  }
}
