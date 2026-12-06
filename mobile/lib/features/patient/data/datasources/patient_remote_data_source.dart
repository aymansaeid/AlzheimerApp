import '../models/patient_dashboard_model.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/core/errors/exceptions.dart';

abstract class PatientRemoteDataSource {
  Future<PatientDashboardModel> getPatientDashboard();
}

@LazySingleton(as: PatientRemoteDataSource)
class PatientRemoteDataSourceImpl implements PatientRemoteDataSource {
  final Dio dio;

  PatientRemoteDataSourceImpl(this.dio);

  @override
  Future<PatientDashboardModel> getPatientDashboard() async {
    try {
      final response = await dio.get('/api/Patient/Dashboard');
      if (response.data is Map<String, dynamic>) {
        return PatientDashboardModel.fromJson(response.data as Map<String, dynamic>);
      }
      throw ServerException(message: 'Sunucudan geçersiz bir yanıt alındı.');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'PatientRemoteDataSource.getPatientDashboard',
        stackTrace: stack,
      );
    }
  }
}

