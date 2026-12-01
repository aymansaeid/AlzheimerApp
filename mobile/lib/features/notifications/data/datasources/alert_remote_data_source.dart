import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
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
    } on DioException catch (e) {
      final parsedMsg = _parseProblemDetails(e);
      debugPrint(
        'AlertRemoteDataSource [getPatientAlerts] DioException: $parsedMsg',
      );
      throw ServerException(message: parsedMsg);
    } catch (e, stack) {
      debugPrint(
        'AlertRemoteDataSource [getPatientAlerts] Generic Exception: $e\n$stack',
      );
      throw ServerException(message: e.toString());
    }
  }

  @override
  Future<void> markAlertAsRead(String alertId) async {
    try {
      await dio.put('/api/Alerts/$alertId/read');
    } on DioException catch (e) {
      final parsedMsg = _parseProblemDetails(e);
      debugPrint(
        'AlertRemoteDataSource [markAlertAsRead] DioException: $parsedMsg',
      );
      throw ServerException(message: parsedMsg);
    } catch (e, stack) {
      debugPrint(
        'AlertRemoteDataSource [markAlertAsRead] Generic Exception: $e\n$stack',
      );
      throw ServerException(message: e.toString());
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
    } on DioException catch (e) {
      final parsedMsg = _parseProblemDetails(e);
      debugPrint(
        'AlertRemoteDataSource [markAllAlertsAsRead] DioException: $parsedMsg',
      );
      throw ServerException(message: parsedMsg);
    } catch (e, stack) {
      debugPrint(
        'AlertRemoteDataSource [markAllAlertsAsRead] Generic Exception: $e\n$stack',
      );
      throw ServerException(message: e.toString());
    }
  }

  @override
  Future<void> deleteAlert(String alertId) async {
    try {
      await dio.delete('/api/Alerts/$alertId');
    } on DioException catch (e) {
      final parsedMsg = _parseProblemDetails(e);
      debugPrint(
        'AlertRemoteDataSource [deleteAlert] DioException: $parsedMsg',
      );
      throw ServerException(message: parsedMsg);
    } catch (e, stack) {
      debugPrint(
        'AlertRemoteDataSource [deleteAlert] Generic Exception: $e\n$stack',
      );
      throw ServerException(message: e.toString());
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
    } on DioException catch (e) {
      final parsedMsg = _parseProblemDetails(e);
      debugPrint(
        'AlertRemoteDataSource [deleteAllAlerts] DioException: $parsedMsg',
      );
      throw ServerException(message: parsedMsg);
    } catch (e, stack) {
      debugPrint(
        'AlertRemoteDataSource [deleteAllAlerts] Generic Exception: $e\n$stack',
      );
      throw ServerException(message: e.toString());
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
    } on DioException catch (e) {
      final parsedMsg = _parseProblemDetails(e);
      debugPrint(
        'AlertRemoteDataSource [triggerEmergencyAlert] DioException: $parsedMsg',
      );
      throw ServerException(message: parsedMsg);
    } catch (e, stack) {
      debugPrint(
        'AlertRemoteDataSource [triggerEmergencyAlert] Generic Exception: $e\n$stack',
      );
      throw ServerException(message: e.toString());
    }
  }

  String _parseProblemDetails(DioException e) {
    if (e.response?.data is Map<String, dynamic>) {
      final data = e.response!.data as Map<String, dynamic>;
      if (data.containsKey('detail') &&
          data['detail'] != null &&
          data['detail'].toString().isNotEmpty) {
        return data['detail'].toString();
      }
      if (data.containsKey('title') &&
          data['title'] != null &&
          data['title'].toString().isNotEmpty) {
        return data['title'].toString();
      }
      if (data.containsKey('errors') && data['errors'] is Map) {
        final errors = data['errors'] as Map;
        final messages = <String>[];
        errors.forEach((_, value) {
          if (value is List) {
            messages.add(value.join(', '));
          } else if (value is String) {
            messages.add(value);
          }
        });
        if (messages.isNotEmpty) {
          return messages.join('\n');
        }
      }
    }
    return e.message ?? 'Bilinmeyen bir sunucu hatası oluştu.';
  }
}
