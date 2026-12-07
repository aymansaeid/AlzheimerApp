import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/widgets/app_snack_bar.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_state.dart';

import '../bloc/profile_bloc.dart';
import '../bloc/profile_state.dart';
import '../widgets/edit_profile_form.dart';
import '../widgets/profile_bloc_listener_helper.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) {
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && route != null && route.isActive) {
          Navigator.of(context).removeRoute(route);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ProfileBloc>(),
      child: BlocConsumer<ProfileBloc, ProfileState>(
        listener: (context, profileState) {
          handleProfileBlocCommonSideEffects(context, profileState);

          if (profileState.updatedProfile != null) {
            final updated = profileState.updatedProfile!;
            context.read<AuthBloc>().add(
              AuthUserProfileUpdated(
                fullName: updated.fullName,
                email: updated.email,
                phone: updated.phone,
              ),
            );
            AppSnackBar.showSuccess(context, 'Profil bilgileri güncellendi.');
            Navigator.of(context).pop(true);
          }
        },
        builder: (context, profileState) {
          final isAvatarBusy = profileState.isAvatarLoading;

          return PopScope(
            canPop: !isAvatarBusy,
            child: Scaffold(
              appBar: AppBar(
                leading: IconButton(
                  icon: const BackButtonIcon(),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: isAvatarBusy
                      ? null
                      : () => Navigator.of(context).maybePop(),
                ),
                title: const Text('Profili Düzenle'),
                centerTitle: true,
              ),
              body: BlocBuilder<AuthBloc, AuthState>(
                builder: (context, authState) {
                  if (authState is! AuthAuthenticated) {
                    return const Center(
                      child: Text('Kullanıcı bilgisi bulunamadı.'),
                    );
                  }

                  return EditProfileForm(
                    user: authState.user,
                    profileState: profileState,
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
