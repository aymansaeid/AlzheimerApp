import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/error_handler.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/invite_response_model.dart';

abstract class FollowerRemoteDataSource {
  Future<bool> checkHasAdmin(String patientId);
  Future<InviteResponseModel> generateInvite(String patientId, bool isPrimary);
  Future<bool> acceptInvite(String inviteCode, String relationship);
}

@LazySingleton(as: FollowerRemoteDataSource)
class FollowerRemoteDataSourceImpl implements FollowerRemoteDataSource {
  final Dio dio;

  FollowerRemoteDataSourceImpl(this.dio);

  @override
  Future<bool> checkHasAdmin(String patientId) async {
    try {
      final response = await dio.get(
        '/api/Follower/patient/$patientId/has-admin',
      );
      if (response.data is bool) {
        return response.data as bool;
      }
      if (response.data is Map) {
        final map = response.data as Map;
        return (map['hasAdmin'] ?? map['has_admin'] ?? false) == true;
      }
      return false;
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'FollowerRemoteDataSource.checkHasAdmin',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<InviteResponseModel> generateInvite(
    String patientId,
    bool isPrimary,
  ) async {
    try {
      final response = await dio.post(
        '/api/Follower/invite/generate',
        data: {'patientId': patientId, 'isPrimaryInvite': isPrimary},
      );
      if (response.data is Map<String, dynamic>) {
        return InviteResponseModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw ServerException(message: 'Sunucudan geçersiz bir yanıt alındı.');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'FollowerRemoteDataSource.generateInvite',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<bool> acceptInvite(String inviteCode, String relationship) async {
    try {
      final response = await dio.post(
        '/api/Follower/invite/accept',
        data: {'inviteCode': inviteCode, 'relationship': relationship},
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      }
      return false;
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'FollowerRemoteDataSource.acceptInvite',
        stackTrace: stack,
      );
    }
  }
}
