import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/patient_setup/patient_setup_bloc.dart';
import '../bloc/patient_setup/patient_setup_event.dart';
import '../bloc/patient_setup/patient_setup_state.dart';
import '../widgets/patient_invite_code_card.dart';
import '../widgets/setup_header.dart';
import '../widgets/setup_logout_button.dart';

class PatientSetupScreen extends StatelessWidget {
  const PatientSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = context.read<AuthBloc>().state;
    final patientId = authState is AuthAuthenticated ? authState.user.id : '';

    return BlocProvider(
      create: (_) =>
          getIt<PatientSetupBloc>()..add(CheckAdminStatus(patientId)),
      child: BlocConsumer<PatientSetupBloc, PatientSetupState>(
        listener: (context, state) {
          if (state is PatientSetupHasAdminInitial) {
            context.goNamed('patient_home');
          } else if (state is PatientSetupHasAdminRefreshed) {
            AppSnackBar.showSuccess(
              context,
              'Takipçiniz başarıyla bağlandı! Ana sayfaya yönlendiriliyorsunuz...',
            );
            Future.delayed(const Duration(seconds: 1), () {
              if (context.mounted) {
                context.goNamed('patient_home');
              }
            });
          } else if (state is PatientSetupError) {
            AppSnackBar.showError(context, state.message);
          }
        },
        builder: (context, state) {
          if (state is PatientSetupNoAdmin) {
            return Scaffold(
              backgroundColor: theme.colorScheme.surface,
              appBar: AppBar(
                title: const Text('Hesap Kurulumu'),
                centerTitle: true,
                backgroundColor: Colors.transparent,
                elevation: 0,
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SetupHeader(
                      emoji: '👴',
                      title: 'Takipçi Bağlantısı Gerekli',
                      description:
                          'Uygulamayı kullanabilmeniz için öncelikle bir yakınınızın (takipçinizin) hesabınıza bağlanması gerekmektedir.',
                    ),
                    const SizedBox(height: 40),
                    PatientInviteCodeCard(
                      inviteCode: state.inviteResponse.inviteCode,
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.read<PatientSetupBloc>().add(
                          RefreshAdminStatus(patientId),
                        );
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Bağlandım / Kontrol Et'),
                    ),
                    const SizedBox(height: 16),
                    const SetupLogoutButton(),
                  ],
                ),
              ),
            );
          }

          return Scaffold(
            backgroundColor: theme.colorScheme.surface,
            body: const Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }
}
