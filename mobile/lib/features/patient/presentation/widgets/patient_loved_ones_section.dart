import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/phone_launcher.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../care_network/domain/entities/care_team_member.dart';
import '../../../memory_content/features/feed/presentation/bloc/memory_bloc.dart';
import '../../domain/entities/loved_one.dart';
import 'loved_ones_grid.dart';

class PatientLovedOnesSection extends StatelessWidget {
  final List<LovedOne> lovedOnes;
  final BoxConstraints constraints;
  final bool isSendingSos;

  const PatientLovedOnesSection({
    super.key,
    required this.lovedOnes,
    required this.constraints,
    required this.isSendingSos,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle(text: 'Sevdiklerin'),
        if (lovedOnes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20.0),
            child: Center(
              child: Text(
                'Henüz eklenmiş bir yakınınız yok.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          IgnorePointer(
            ignoring: isSendingSos,
            child: LovedOnesGrid(
              lovedOnes: lovedOnes,
              constraints: constraints,
              onCallLovedOne: (lovedOne) => PhoneLauncher.confirmAndCallPhone(
                context,
                personName: lovedOne.fullName,
                relationship: lovedOne.relationshipType,
                rawPhone: lovedOne.phone,
              ),
              onMemoryPersonTapped: (lovedOne) =>
                  _openLovedOneDetail(context, lovedOne),
            ),
          ),
      ],
    );
  }

  void _openLovedOneDetail(BuildContext context, LovedOne lovedOne) {
    if (isSendingSos) return;

    final authState = context.read<AuthBloc>().state;
    final patientId =
        authState is AuthAuthenticated ? authState.user.id : '';

    final member = CareTeamMember(
      id: lovedOne.followerId,
      fullName: lovedOne.fullName,
      role: lovedOne.isPrimary ? 'Admin' : 'Viewer',
      joinedAt: DateTime.tryParse(lovedOne.joinedAt) ?? DateTime.now(),
      phoneNumber: lovedOne.phone,
      profilePhotoUrl: lovedOne.profilePhotoUrl,
      relationshipType: lovedOne.relationshipType,
    );

    context.pushNamed(
      'user_detail',
      pathParameters: {'id': lovedOne.followerId},
      queryParameters: {
        if (patientId.isNotEmpty) 'patientId': patientId,
      },
      extra: {
        'user': member,
        'isPatientView': true,
        'memoryBloc': context.read<MemoryBloc>(),
      },
    );
  }
}
