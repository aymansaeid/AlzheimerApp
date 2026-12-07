import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';

class SetupLogoutButton extends StatelessWidget {
  const SetupLogoutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () {
        context.read<AuthBloc>().add(AuthLogoutRequested());
      },
      style: AppButtonStyles.destructiveElevated(context),
      icon: const Icon(Icons.logout_rounded),
      label: const Text('Çıkış Yap'),
    );
  }
}
