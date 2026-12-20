import 'package:material_ui/material_ui.dart';

import 'role_card.dart';

class RoleSelector extends StatelessWidget {
  final String selectedRole;
  final ValueChanged<String> onRoleSelected;

  const RoleSelector({
    super.key,
    required this.selectedRole,
    required this.onRoleSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Rolünüz',
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: RoleCard(
                title: 'Hasta',
                icon: '👴',
                isSelected: selectedRole == 'patient',
                onTap: () => onRoleSelected('patient'),
                theme: theme,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: RoleCard(
                title: 'Takipçi',
                icon: '👩‍⚕️',
                isSelected: selectedRole == 'caregiver',
                onTap: () => onRoleSelected('caregiver'),
                theme: theme,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
