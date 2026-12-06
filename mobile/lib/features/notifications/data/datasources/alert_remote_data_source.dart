import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/error_handler.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/alert_model.dart';

abstract class AlertRemoteDataSource {
  Future<List<AlertModel>> getPatientAlerts(String patientId);
  Future<void> markAlertAsRead(String alertId);
  Future<int> markAllAlertsAsRead(String patientId);
  Future<void> deleteAlert(String alertId);
  Future<int> deleteAllAlerts(String patientId);
  Future<void> triggerEmergencyAlert({
    double? latitude,
    double? longitude,
    String? message,
  });
}

@LazySingleton(as: AlertRemoteDataSource)
class AlertRemoteDataSourceImpl implements AlertRemoteDataSource {
  final Dio dio;

  AlertRemoteDataSourceImpl(this.dio);

  @override
  Future<List<AlertModel>> getPatientAlerts(String patientId) async {
    try {
      final response = await dio.get('/api/Alerts/patient/$patientId');
      if (response.data is List) {
        return (response.data as List)
            .map((item) => AlertModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      throw ServerException(message: 'Sunucudan geçersiz bir yanıt alındı.');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'AlertRemoteDataSource.getPatientAlerts',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> markAlertAsRead(String alertId) async {
    try {
      await dio.put('/api/Alerts/$alertId/read');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'AlertRemoteDataSource.markAlertAsRead',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<int> markAllAlertsAsRead(String patientId) async {
    try {
      final response = await dio.put('/api/Alerts/patient/$patientId/read-all');
      if (response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        return (data['marked'] as num?)?.toInt() ?? 0;
      }
      return 0;
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'AlertRemoteDataSource.markAllAlertsAsRead',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> deleteAlert(String alertId) async {
    try {
      await dio.delete('/api/Alerts/$alertId');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'AlertRemoteDataSource.deleteAlert',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<int> deleteAllAlerts(String patientId) async {
    try {
      final response = await dio.delete('/api/Alerts/patient/$patientId');
      if (response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        return (data['deleted'] as num?)?.toInt() ?? 0;
      }
      return 0;
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'AlertRemoteDataSource.deleteAllAlerts',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> triggerEmergencyAlert({
    double? latitude,
    double? longitude,
    String? message,
  }) async {
    try {
      await dio.post(
        '/api/Alerts/emergency',
        data: {
          'latitude': latitude,
          'longitude': longitude,
          'message': message,
        },
      );
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'AlertRemoteDataSource.triggerEmergencyAlert',
        stackTrace: stack,
      );
    }
  }
}
