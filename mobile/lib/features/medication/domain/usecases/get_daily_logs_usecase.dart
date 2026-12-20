import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/features/medication/domain/repositories/medicine_log_repository.dart';
import '../../../../core/errors/failures.dart';
import '../entities/medicine_log.dart';

@lazySingleton
class GetDailyLogsUseCase {
  final MedicineLogRepository repository;

  GetDailyLogsUseCase(this.repository);

  Future<Either<Failure, List<MedicineLog>>> call(
    String patientId,
    DateTime date,
  ) {
    return repository.getDailyLogs(patientId, date);
  }
}
