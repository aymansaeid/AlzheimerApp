import 'dart:async';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/error_handler.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/medicine_log.dart';
import '../../domain/repositories/medicine_log_repository.dart';
import '../datasources/medicine_log_remote_data_source.dart';

@LazySingleton(as: MedicineLogRepository)
class MedicineLogRepositoryImpl implements MedicineLogRepository {
  final MedicineLogRemoteDataSource remoteDataSource;

  MedicineLogRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, List<MedicineLog>>> getDailyLogs(
    String patientId,
    DateTime date,
  ) async {
    try {
      final logs = await remoteDataSource.getDailyLogs(patientId, date);
      return Right(logs);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'MedicineLogRepositoryImpl.getDailyLogs',
          stackTrace: stack,
        ),
      );
    }
  }

  @override
  Future<Either<Failure, void>> updateMedicineStatus(
    String logId,
    int status,
    String? note,
  ) async {
    try {
      await remoteDataSource.updateMedicineStatus(logId, status, note);
      return const Right(null);
    } catch (e, stack) {
      return Left(
        ErrorHandler.toFailure(
          e,
          source: 'MedicineLogRepositoryImpl.updateMedicineStatus',
          stackTrace: stack,
        ),
      );
    }
  }
}
