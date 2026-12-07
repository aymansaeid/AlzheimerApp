import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/core/widgets/app_snack_bar.dart';
import 'package:mobile/core/widgets/app_text_field.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import '../../domain/entities/profile_update_entity.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import 'profile_avatar_section.dart';

class EditProfileForm extends StatefulWidget {
  final User user;
  final ProfileState profileState;

  const EditProfileForm({
    super.key,
    required this.user,
    required this.profileState,
  });

  @override
  State<EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<EditProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController(text: widget.user.fullName);
    _emailController = TextEditingController(text: widget.user.email);
    _phoneController = TextEditingController(text: widget.user.phone ?? '');
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    super.dispose();
  }

  void _onSave() {
    if (widget.profileState.isAvatarLoading ||
        widget.profileState.isUpdatingProfile) {
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final user = widget.user;
    final newFullName = _fullNameController.text.trim();
    final newEmail = _emailController.text.trim();
    final newPhone = _phoneController.text.trim();
    final newPassword = _newPasswordController.text;
    final currentPassword = _currentPasswordController.text;

    final fullNameChanged = newFullName != user.fullName;
    final emailChanged = newEmail != user.email;
    final phoneChanged = newPhone != (user.phone ?? '');
    final passwordChanged = newPassword.isNotEmpty;

    if (!fullNameChanged &&
        !emailChanged &&
        !phoneChanged &&
        !passwordChanged) {
      AppSnackBar.showInfo(context, 'Herhangi bir değişiklik yapılmadı.');
      return;
    }

    context.read<ProfileBloc>().add(
      ProfileUpdateRequested(
        user: ProfileUpdateEntity(
          fullName: fullNameChanged ? newFullName : null,
          email: emailChanged ? newEmail : null,
          phone: phoneChanged ? newPhone : null,
          currentPassword: (emailChanged || passwordChanged)
              ? currentPassword
              : null,
          newPassword: passwordChanged ? newPassword : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBusy =
        widget.profileState.isUpdatingProfile ||
        widget.profileState.isAvatarLoading;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ProfileAvatarSection(
              user: widget.user,
              isLoading: widget.profileState.isAvatarLoading,
            ),
            const SizedBox(height: 32),
            AppTextField(
              label: 'Ad Soyad',
              icon: Icons.person_outline,
              controller: _fullNameController,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ad soyad boş bırakılamaz';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'E-posta',
              icon: Icons.email_outlined,
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'E-posta alanı boş bırakılamaz';
                }
                if (!RegExp(
                  r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                ).hasMatch(value.trim())) {
                  return 'Geçerli bir e-posta adresi giriniz';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Telefon (Temizlemek için boş bırakın)',
              icon: Icons.phone_outlined,
              controller: _phoneController,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 24),
            Text(
              'Güvenlik (E-posta veya şifre değişikliği için)',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Mevcut Şifre',
              icon: Icons.lock_outline,
              controller: _currentPasswordController,
              obscureText: true,
              validator: (value) {
                final emailChanged =
                    _emailController.text.trim() != widget.user.email;
                final passwordChanged = _newPasswordController.text.isNotEmpty;
                if ((emailChanged || passwordChanged) &&
                    (value == null || value.isEmpty)) {
                  return 'E-posta veya şifre değiştirmek için mevcut şifrenizi girin';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Yeni Şifre (Opsiyonel)',
              icon: Icons.lock_reset_outlined,
              controller: _newPasswordController,
              obscureText: true,
              validator: (value) {
                if (value != null && value.isNotEmpty && value.length < 6) {
                  return 'Yeni şifre en az 6 karakter olmalıdır';
                }
                return null;
              },
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isBusy ? null : _onSave,
                label: widget.profileState.isUpdatingProfile
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Değişiklikleri Kaydet'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
