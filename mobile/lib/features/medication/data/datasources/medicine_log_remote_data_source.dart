import '../models/medicine_log_model.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/error_handler.dart';

abstract class MedicineLogRemoteDataSource {
  Future<List<MedicineLogModel>> getDailyLogs(String patientId, DateTime date);
  Future<void> updateMedicineStatus(String logId, int status, String? note);
}

@LazySingleton(as: MedicineLogRemoteDataSource)
class MedicineLogRemoteDataSourceImpl implements MedicineLogRemoteDataSource {
  final Dio dio;

  MedicineLogRemoteDataSourceImpl(this.dio);

  @override
  Future<List<MedicineLogModel>> getDailyLogs(
    String patientId,
    DateTime date,
  ) async {
    try {
      final cleanDate =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

      final response = await dio.get(
        '/api/MedicineLogs/patient/$patientId/date/$cleanDate',
      );

      if (response.data is List) {
        return (response.data as List)
            .map(
              (json) => MedicineLogModel.fromJson(json as Map<String, dynamic>),
            )
            .toList();
      }
      return [];
    } on DioException catch (e, stack) {
      if (e.response?.statusCode == 400 || e.response?.statusCode == 404) {
        return [];
      }
      throw ErrorHandler.handle(
        e,
        source: 'MedicineLogRemoteDataSource.getDailyLogs',
        stackTrace: stack,
      );
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'MedicineLogRemoteDataSource.getDailyLogs',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> updateMedicineStatus(
    String logId,
    int status,
    String? note,
  ) async {
    try {
      await dio.put(
        '/api/MedicineLogs/$logId/status',
        data: {
          'status': status,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'MedicineLogRemoteDataSource.updateMedicineStatus',
        stackTrace: stack,
      );
    }
  }
}
