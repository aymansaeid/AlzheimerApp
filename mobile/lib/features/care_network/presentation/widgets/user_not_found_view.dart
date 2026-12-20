import 'package:material_ui/material_ui.dart';

class UserNotFoundView extends StatelessWidget {
  const UserNotFoundView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'Kullanıcı bulunamadı veya ağdan çıkarıldı.',
            style: theme.textTheme.titleMedium,
          ),
        ],
      ),
    );
  }
}
