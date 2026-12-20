import 'package:equatable/equatable.dart';
import '../../../caregiver/domain/entities/followed_patient.dart';

abstract class CareNetworkEvent extends Equatable {
  const CareNetworkEvent();

  @override
  List<Object?> get props => [];
}

class FetchCareNetwork extends CareNetworkEvent {
  final String currentUserId;
  final List<FollowedPatient> patients;

  const FetchCareNetwork(this.currentUserId, {required this.patients});

  @override
  List<Object?> get props => [currentUserId, patients];
}

class GenerateInviteClicked extends CareNetworkEvent {
  final String patientId;

  const GenerateInviteClicked(this.patientId);

  @override
  List<Object?> get props => [patientId];
}

class RemoveMemberClicked extends CareNetworkEvent {
  final String patientId;
  final String followerId;

  const RemoveMemberClicked({
    required this.patientId,
    required this.followerId,
  });

  @override
  List<Object?> get props => [patientId, followerId];
}

class LeaveTeamClicked extends CareNetworkEvent {
  final String patientId;

  const LeaveTeamClicked(this.patientId);

  @override
  List<Object?> get props => [patientId];
}

class ClearGeneratedInvite extends CareNetworkEvent {}

class AcceptInviteClicked extends CareNetworkEvent {
  final String inviteCode;
  final String relationship;

  const AcceptInviteClicked({
    required this.inviteCode,
    required this.relationship,
  });

  @override
  List<Object?> get props => [inviteCode, relationship];
}

class TransferAdminClicked extends CareNetworkEvent {
  final String patientId;
  final String newAdminId;

  const TransferAdminClicked({
    required this.patientId,
    required this.newAdminId,
  });

  @override
  List<Object?> get props => [patientId, newAdminId];
}

class RefreshPatientTeam extends CareNetworkEvent {
  final String patientId;

  const RefreshPatientTeam(this.patientId);

  @override
  List<Object?> get props => [patientId];
}

class UpdateMemberRelationshipClicked extends CareNetworkEvent {
  final String patientId;
  final String followerId;
  final String relationship;

  const UpdateMemberRelationshipClicked({
    required this.patientId,
    required this.followerId,
    required this.relationship,
  });

  @override
  List<Object?> get props => [patientId, followerId, relationship];
}
