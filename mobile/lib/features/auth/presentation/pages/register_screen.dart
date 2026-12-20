import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/services/permission_service.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/image_preview_dialog.dart';
import '../../../../core/widgets/profile_picture_options_sheet.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../cubit/register_cubit.dart';
import '../cubit/register_state.dart';
import '../widgets/auth_layout.dart';
import '../widgets/register_form.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _goToLogin(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed('login');
    }
  }

  Future<void> _onAvatarTap(
    BuildContext context,
    RegisterCubit cubit,
    bool hasPhoto,
  ) async {
    final action = await showProfilePictureOptionsSheet(
      context,
      hasPhoto: hasPhoto,
    );
    if (action == null || !context.mounted) return;

    switch (action) {
      case ProfilePictureAction.view:
        final avatarFile = cubit.state.selectedAvatarFile;
        if (avatarFile != null) {
          await ImagePreviewDialog.show(
            context,
            imageSource: avatarFile.path,
            isLocalFile: true,
          );
        }
        break;
      case ProfilePictureAction.camera:
        await cubit.pickAvatar(ImageSource.camera);
        break;
      case ProfilePictureAction.gallery:
        await cubit.pickAvatar(ImageSource.gallery);
        break;
      case ProfilePictureAction.remove:
        cubit.removeAvatar();
        break;
    }
  }

  Future<void> _onSubmit(
    BuildContext context,
    RegisterCubit registerCubit,
    RegisterState registerState,
  ) async {
    if (!_formKey.currentState!.validate()) return;

    String? profilePhotoUrl;
    if (registerState.selectedAvatarFile != null) {
      profilePhotoUrl = await registerCubit.uploadAvatarIfSelected();
      if (profilePhotoUrl == null) {
        return;
      }
    }

    if (!context.mounted) return;

    context.read<AuthBloc>().add(
      AuthRegisterRequested(
        fullName: _fullNameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        phone: _phoneController.text,
        role: registerState.selectedRole == 'patient' ? 0 : 1,
        profilePhotoUrl: profilePhotoUrl,
      ),
    );
  }

  void _showPermissionDialog(BuildContext context, String type) {
    final label = type == 'camera' ? 'kamera' : 'galeri';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İzin Gerekli'),
        content: Text(
          'Profil fotoğrafı seçmek için $label izni vermeniz gerekiyor.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              getIt<PermissionService>().openSettings();
            },
            child: const Text('Ayarlara Git'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<AuthBloc>()),
        BlocProvider(create: (_) => getIt<RegisterCubit>()),
      ],
      child: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthAuthenticated) {
            if (state.user.role == 'patient') {
              if (state.isSetupComplete) {
                context.goNamed('patient_home');
              } else {
                context.goNamed('patient_setup');
              }
            } else {
              if (state.isSetupComplete) {
                context.goNamed('caregiver_dashboard');
              } else {
                context.goNamed('caregiver_setup');
              }
            }
          } else if (state is AuthError) {
            AppSnackBar.showError(context, state.message);
          }
        },
        builder: (context, authState) {
          return BlocConsumer<RegisterCubit, RegisterState>(
            listener: (context, registerState) {
              if (registerState.errorMessage != null) {
                AppSnackBar.showError(context, registerState.errorMessage!);
              }
              if (registerState.permissionDeniedType != null) {
                _showPermissionDialog(
                  context,
                  registerState.permissionDeniedType!,
                );
                context.read<RegisterCubit>().clearPermissionWarning();
              }
            },
            builder: (context, registerState) {
              final registerCubit = context.read<RegisterCubit>();
              final isBusy =
                  authState is AuthLoading || registerState.isLoading;

              return PopScope(
                canPop: !isBusy,
                child: AuthLayout(
                  title: 'Hesap Oluştur',
                  subtitle: 'Sisteme katılmak için bilgilerinizi girin',
                  showLogo: false,
                  titleInAppBar: true,
                  onBack: () => _goToLogin(context),
                  isBackEnabled: !isBusy,
                  child: RegisterForm(
                    formKey: _formKey,
                    fullNameController: _fullNameController,
                    emailController: _emailController,
                    passwordController: _passwordController,
                    phoneController: _phoneController,
                    selectedAvatarFile: registerState.selectedAvatarFile,
                    selectedRole: registerState.selectedRole,
                    isAvatarLoading: registerState.isLoading,
                    isBusy: isBusy,
                    onAvatarTap: () => _onAvatarTap(
                      context,
                      registerCubit,
                      registerState.selectedAvatarFile != null,
                    ),
                    onRoleSelected: registerCubit.selectRole,
                    onSubmit: () => _onSubmit(
                      context,
                      registerCubit,
                      registerState,
                    ),
                    onLoginTap: () => _goToLogin(context),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
