import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../../core/di/injection.dart';
import '../../../../../care_network/domain/entities/care_team_member.dart';
import '../../../../../care_network/domain/repositories/care_network_repository.dart';
import '../../../../../care_network/presentation/bloc/care_network_bloc.dart';
import '../../../../../care_network/presentation/bloc/care_network_state.dart';

/// Resolves the uploader's relationship type (e.g. "Oğlu", "Kızı") for [patientId].
///
/// Checks an ancestor [CareNetworkBloc] first, then falls back to
/// [CareNetworkRepository.getCareTeam]. Returns `'Yakını'` if unavailable.
Future<String> resolveUploaderRelationship({
  required BuildContext context,
  required String patientId,
  required String uploaderId,
  String fallback = 'Yakını',
}) async {
  if (patientId.isEmpty || uploaderId.isEmpty) {
    return fallback;
  }

  String? matchFromTeam(List<CareTeamMember> team) {
    for (final member in team) {
      if (member.id == uploaderId) {
        final relation = member.relationshipType?.trim() ?? '';
        if (relation.isNotEmpty) return relation;
      }
    }
    return null;
  }

  try {
    final careNetworkState = context.read<CareNetworkBloc>().state;
    if (careNetworkState is CareNetworkLoaded) {
      final team = careNetworkState.patientTeams[patientId];
      if (team != null) {
        final found = matchFromTeam(team);
        if (found != null) return found;
      }
    }
  } catch (_) {
    // CareNetworkBloc may not be in the ancestor tree when opened on root navigator.
  }

  try {
    final result = await getIt<CareNetworkRepository>().getCareTeam(patientId);
    final resolved = result.fold<String>(
      (_) => fallback,
      (team) => matchFromTeam(team) ?? fallback,
    );
    return resolved;
  } catch (_) {
    return fallback;
  }
}
