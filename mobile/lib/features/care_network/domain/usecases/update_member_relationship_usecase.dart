import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/errors/failures.dart';
import '../entities/care_team_member.dart';
import '../repositories/care_network_repository.dart';

@lazySingleton
class UpdateMemberRelationshipUseCase {
  final CareNetworkRepository repository;

  UpdateMemberRelationshipUseCase(this.repository);

  Future<Either<Failure, CareTeamMember>> call({
    required String patientId,
    required String followerId,
    required String relationship,
  }) {
    return repository.updateMemberRelationship(
      patientId: patientId,
      followerId: followerId,
      relationship: relationship,
    );
  }
}
