import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/core/cache/app_image_cache_manager.dart';
import 'package:mobile/core/errors/error_handler.dart';
import 'package:mobile/core/errors/exceptions.dart';
import '../models/dashboard_summary_model.dart';
import '../models/followed_patient_model.dart';

abstract class DashboardRemoteDataSource {
  Future<DashboardSummaryModel> getPatientDashboardSummary(String patientId);
  Future<List<FollowedPatientModel>> getFollowedPatients();
}

@LazySingleton(as: DashboardRemoteDataSource)
class DashboardRemoteDataSourceImpl implements DashboardRemoteDataSource {
  final Dio dio;

  DashboardRemoteDataSourceImpl(this.dio);

  @override
  Future<DashboardSummaryModel> getPatientDashboardSummary(
    String patientId,
  ) async {
    try {
      final response = await dio.get(
        '/api/Follower/patient/$patientId/dashboard',
      );
      if (response.data is Map<String, dynamic>) {
        final summary = DashboardSummaryModel.fromJson(
          response.data as Map<String, dynamic>,
        );
        AppImageCacheManager.trackProfilePhotoUrl(
          summary.patientId,
          summary.profilePhotoUrl,
        );
        return summary;
      }
      throw ServerException(message: 'Sunucudan geçersiz bir yanıt alındı.');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'DashboardRemoteDataSource.getPatientDashboardSummary',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<List<FollowedPatientModel>> getFollowedPatients() async {
    try {
      final response = await dio.get('/api/Follower/my-patients');
      if (response.data is List) {
        final patients = (response.data as List)
            .map(
              (p) => FollowedPatientModel.fromJson(p as Map<String, dynamic>),
            )
            .toList();
        for (final p in patients) {
          AppImageCacheManager.trackProfilePhotoUrl(
            p.patientId,
            p.profilePhotoUrl,
          );
        }
        return patients;
      }
      return [];
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'DashboardRemoteDataSource.getFollowedPatients',
        stackTrace: stack,
      );
    }
  }
}
