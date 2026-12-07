import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar_circle.dart';
import '../../domain/entities/followed_patient.dart';

class PatientSelector extends StatelessWidget {
  final List<FollowedPatient> patients;
  final String selectedPatientId;
  final ValueChanged<String> onPatientSelected;

  const PatientSelector({
    super.key,
    required this.patients,
    required this.selectedPatientId,
    required this.onPatientSelected,
  });

  String _getInitials(String fullName) {
    if (fullName.trim().isEmpty) return '?';
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SizedBox(
      height: 50,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: patients.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final patient = patients[index];
          final isSelected = patient.patientId == selectedPatientId;

          final bgColor = isSelected
              ? colorScheme.primary
              : colorScheme.surfaceContainerHighest.withValues(alpha: 0.65);
          final textColor = isSelected
              ? colorScheme.onPrimary
              : colorScheme.onSurface;
          final borderSide = isSelected
              ? BorderSide.none
              : BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.55),
                );

          return Material(
            color: bgColor,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.full,
              side: borderSide,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onPatientSelected(patient.patientId),
              borderRadius: AppRadius.full,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AvatarCircle(
                      initials: _getInitials(patient.fullName),
                      size: 32,
                      imageUrl: patient.profilePhotoUrl,
                      backgroundColor: isSelected
                          ? colorScheme.onPrimary.withValues(alpha: 0.2)
                          : colorScheme.primary.withValues(alpha: 0.12),
                      textStyle: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? colorScheme.onPrimary
                            : colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      patient.fullName,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: textColor,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
