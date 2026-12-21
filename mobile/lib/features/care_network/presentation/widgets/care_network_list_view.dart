import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/widgets/tab_scroll_to_top_scope.dart';
import 'package:mobile/features/care_network/domain/entities/care_team_member.dart';
import 'package:mobile/features/caregiver/domain/entities/followed_patient.dart';

import 'patient_section_card.dart';

class CareNetworkListView extends StatelessWidget {
  final List<FollowedPatient> patients;
  final Map<String, List<CareTeamMember>> patientTeams;
  final Map<String, bool> isAdminForPatient;
  final String? currentUserId;
  final Future<void> Function() onRefresh;
  final void Function(String patientId) onInvitePressed;
  final void Function(String patientId, String patientName) onLeavePressed;
  final void Function(String patientId, CareTeamMember member) onMemberTapped;

  const CareNetworkListView({
    super.key,
    required this.patients,
    required this.patientTeams,
    required this.isAdminForPatient,
    required this.currentUserId,
    required this.onRefresh,
    required this.onInvitePressed,
    required this.onLeavePressed,
    required this.onMemberTapped,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: TabScrollToTopListener(
        builder: (context, scrollController) => ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          controller: scrollController,
          padding: const EdgeInsets.all(16.0),
          itemCount: patients.length,
          itemBuilder: (context, index) {
            final patient = patients[index];
            final team = patientTeams[patient.patientId] ?? [];
            final isAdmin = isAdminForPatient[patient.patientId] ?? false;

            return PatientSectionCard(
              patient: patient,
              team: team,
              isAdmin: isAdmin,
              currentUserId: currentUserId,
              onInvitePressed: () => onInvitePressed(patient.patientId),
              onLeavePressed: () =>
                  onLeavePressed(patient.patientId, patient.fullName),
              onMemberTapped: (member) =>
                  onMemberTapped(patient.patientId, member),
            );
          },
        ),
      ),
    );
  }
}
