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

    return SizedBox(
      height: 92,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: patients.length,
        itemBuilder: (context, index) {
          final patient = patients[index];
          final isSelected = patient.patientId == selectedPatientId;

          final appColors = theme.appColors;
          final cardColor = isSelected
              ? appColors.success
              : theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                );
          final textColor = isSelected
              ? appColors.onSuccess
              : theme.colorScheme.onSurface;
          final borderSide = isSelected
              ? BorderSide.none
              : BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.1),
                );

          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Material(
              color: cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: borderSide,
              ),
              child: InkWell(
                onTap: () => onPatientSelected(patient.patientId),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      AvatarCircle(
                        initials: _getInitials(patient.fullName),
                        size: 64,
                        imageUrl: patient.profilePhotoUrl,
                        backgroundColor: isSelected
                            ? appColors.onSuccess.withValues(alpha: 0.2)
                            : theme.colorScheme.primary.withValues(
                                alpha: 0.1,
                              ),
                        textStyle: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isSelected
                              ? appColors.onSuccess
                              : theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            patient.fullName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: textColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
