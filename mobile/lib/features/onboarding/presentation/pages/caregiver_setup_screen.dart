import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../bloc/caregiver_setup/caregiver_setup_bloc.dart';
import '../bloc/caregiver_setup/caregiver_setup_event.dart';
import '../bloc/caregiver_setup/caregiver_setup_state.dart';
import '../widgets/caregiver_invite_form.dart';
import '../widgets/setup_header.dart';
import '../widgets/setup_logout_button.dart';

class CaregiverSetupScreen extends StatelessWidget {
  const CaregiverSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocProvider(
      create: (_) => getIt<CaregiverSetupBloc>()..add(CheckFollowedPatients()),
      child: BlocConsumer<CaregiverSetupBloc, CaregiverSetupState>(
        listener: (context, state) {
          if (state is CaregiverSetupHasPatients) {
            context.goNamed('caregiver_dashboard');
          } else if (state is CaregiverSetupError) {
            AppSnackBar.showError(context, state.message);
          }
        },
        builder: (context, state) {
          if (state is CaregiverSetupLoading ||
              state is CaregiverSetupInitial) {
            return Scaffold(
              backgroundColor: theme.colorScheme.surface,
              body: const Center(child: CircularProgressIndicator()),
            );
          }

          return Scaffold(
            backgroundColor: theme.colorScheme.surface,
            appBar: AppBar(
              title: const Text('Hastaya Bağlan'),
              centerTitle: true,
              backgroundColor: Colors.transparent,
              elevation: 0,
            ),
            body: const SingleChildScrollView(
              padding: EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SetupHeader(
                    emoji: '👩‍⚕️',
                    title: 'Hasta Bağlantısı Kurun',
                    description:
                        'Alzheimer hastası yakınınızın uygulamasında oluşturulan 6 haneli davet kodunu girerek onun takibini yapmaya başlayın.',
                  ),
                  SizedBox(height: 40),
                  CaregiverInviteForm(),
                  SizedBox(height: 16),
                  SetupLogoutButton(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
