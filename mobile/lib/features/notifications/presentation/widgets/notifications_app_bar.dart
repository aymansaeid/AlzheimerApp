import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../bloc/alert_bloc.dart';

class NotificationsAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String? patientName;
  final VoidCallback onDeleteAllPressed;

  const NotificationsAppBar({
    super.key,
    this.patientName,
    required this.onDeleteAllPressed,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasPatientName = patientName != null && patientName!.isNotEmpty;

    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        tooltip: 'Geri',
        onPressed: () => context.pop(),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Bildirimler'),
          if (hasPatientName)
            Text(
              patientName!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
      actions: [
        BlocBuilder<AlertBloc, AlertState>(
          builder: (context, state) {
            if (state is! AlertLoaded || state.alerts.isEmpty) {
              return const SizedBox.shrink();
            }

            if (state.isDeletingAll) {
              return const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            }

            return IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Tümünü sil',
              onPressed: onDeleteAllPressed,
            );
          },
        ),
      ],
    );
  }
}
