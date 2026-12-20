import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/error_handler.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/care_team_member_model.dart';

abstract class CareNetworkRemoteDataSource {
  Future<List<CareTeamMemberModel>> getCareTeam(String patientId);
  Future<String> generateInvite(String patientId);
  Future<void> removeTeamMember(String patientId, String followerId);
  Future<void> leaveTeam(String patientId);
  Future<void> transferAdminRights(String patientId, String newAdminId);
  Future<CareTeamMemberModel> updateMemberRelationship({
    required String patientId,
    required String followerId,
    required String relationship,
  });
}

@LazySingleton(as: CareNetworkRemoteDataSource)
class CareNetworkRemoteDataSourceImpl implements CareNetworkRemoteDataSource {
  final Dio dio;

  CareNetworkRemoteDataSourceImpl(this.dio);

  @override
  Future<List<CareTeamMemberModel>> getCareTeam(String patientId) async {
    try {
      final response = await dio.get('/api/Follower/patient/$patientId/team');
      if (response.data is List) {
        return (response.data as List)
            .map((json) => CareTeamMemberModel.fromJson(json as Map<String, dynamic>))
            .toList();
      }
      throw ServerException(message: 'Sunucudan geçersiz bir yanıt alındı.');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'CareNetworkRemoteDataSource.getCareTeam',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<String> generateInvite(String patientId) async {
    try {
      final response = await dio.post(
        '/api/Follower/invite/generate',
        data: {'patientId': patientId, 'isPrimaryInvite': false},
      );
      if (response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        final inviteCode = data['inviteCode'] ?? data['invite_code'];
        if (inviteCode != null) {
          return inviteCode.toString();
        }
      }
      throw ServerException(message: 'Sunucudan geçersiz davet kodu yanıtı alındı.');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'CareNetworkRemoteDataSource.generateInvite',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> removeTeamMember(String patientId, String followerId) async {
    try {
      await dio.delete('/api/Follower/patient/$patientId/remove/$followerId');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'CareNetworkRemoteDataSource.removeTeamMember',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> leaveTeam(String patientId) async {
    try {
      await dio.delete('/api/Follower/patient/$patientId/leave');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'CareNetworkRemoteDataSource.leaveTeam',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<void> transferAdminRights(String patientId, String newAdminId) async {
    try {
      await dio.put('/api/Follower/patient/$patientId/transfer-admin/$newAdminId');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'CareNetworkRemoteDataSource.transferAdminRights',
        stackTrace: stack,
      );
    }
  }

  @override
  Future<CareTeamMemberModel> updateMemberRelationship({
    required String patientId,
    required String followerId,
    required String relationship,
  }) async {
    try {
      final response = await dio.put(
        '/api/Follower/patient/$patientId/members/$followerId/relationship',
        data: {'relationship': relationship},
      );
      if (response.data is Map<String, dynamic>) {
        return CareTeamMemberModel.fromJson(
          response.data as Map<String, dynamic>,
        );
      }
      throw ServerException(message: 'Sunucudan geçersiz bir yanıt alındı.');
    } catch (e, stack) {
      throw ErrorHandler.handle(
        e,
        source: 'CareNetworkRemoteDataSource.updateMemberRelationship',
        stackTrace: stack,
      );
    }
  }
}
