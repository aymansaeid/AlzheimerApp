import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/cache/app_image_cache_manager.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/core/errors/exceptions.dart';

import '../models/safe_zone_model.dart';
import '../models/tracked_patient_model.dart';

abstract class TrackingRemoteDataSource {
  Future<List<TrackedPatientModel>> getLatestPatients();

  Future<List<SafeZoneModel>> getPatientSafeZones(String patientId);

  Future<SafeZoneModel> createSafeZone({
    required String patientId,
    required SafeZoneModel safeZone,
  });

  Future<void> updateSafeZone({
    required String safeZoneId,
    required SafeZoneModel safeZone,
  });

  Future<void> deleteSafeZone(String safeZoneId);
}

@LazySingleton(as: TrackingRemoteDataSource)
class TrackingRemoteDataSourceImpl implements TrackingRemoteDataSource {
  final Dio _dio;

  TrackingRemoteDataSourceImpl(this._dio);

  @override
  Future<List<TrackedPatientModel>> getLatestPatients() async {
    try {
      final response = await _dio.get('/api/Location/patients/latest');
      if (response.data is List) {
        final patients = (response.data as List)
            .whereType<Map<String, dynamic>>()
            .map(TrackedPatientModel.fromLatestJson)
            .toList();
        for (final p in patients) {
          AppImageCacheManager.trackProfilePhotoUrl(p.id, p.profilePhotoUrl);
        }
        return patients;
      }
      throw ServerException(
        message: 'Sunucudan geçersiz hasta konum yanıtı alındı.',
      );
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'TrackingRemoteDataSource.getLatestPatients',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<List<SafeZoneModel>> getPatientSafeZones(String patientId) async {
    try {
      final response = await _dio.get('/api/SafeZone/patient/$patientId');
      if (response.data is List) {
        return (response.data as List)
            .whereType<Map<String, dynamic>>()
            .map(SafeZoneModel.fromJson)
            .toList();
      }
      return [];
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'TrackingRemoteDataSource.getPatientSafeZones',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<SafeZoneModel> createSafeZone({
    required String patientId,
    required SafeZoneModel safeZone,
  }) async {
    try {
      final response = await _dio.post(
        '/api/SafeZone',
        data: safeZone.toCreateJson(patientId),
      );
      if (response.data is Map<String, dynamic>) {
        return SafeZoneModel.fromJson(response.data as Map<String, dynamic>);
      }
      throw ServerException(message: 'Güvenli bölge oluşturma yanıtı geçersiz.');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'TrackingRemoteDataSource.createSafeZone',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> updateSafeZone({
    required String safeZoneId,
    required SafeZoneModel safeZone,
  }) async {
    try {
      await _dio.put(
        '/api/SafeZone/$safeZoneId',
        data: safeZone.toUpdateJson(),
      );
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'TrackingRemoteDataSource.updateSafeZone',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> deleteSafeZone(String safeZoneId) async {
    try {
      await _dio.delete('/api/SafeZone/$safeZoneId');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'TrackingRemoteDataSource.deleteSafeZone',
        stackTrace: stack,
      );
    }
  }
}
