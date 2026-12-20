import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/app_text_field.dart';
import 'auth_redirect_footer.dart';
import 'register_avatar_section.dart';
import 'role_selector.dart';

class RegisterForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController fullNameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController phoneController;
  final File? selectedAvatarFile;
  final String selectedRole;
  final bool isAvatarLoading;
  final bool isBusy;
  final VoidCallback onAvatarTap;
  final ValueChanged<String> onRoleSelected;
  final VoidCallback onSubmit;
  final VoidCallback onLoginTap;

  const RegisterForm({
    super.key,
    required this.formKey,
    required this.fullNameController,
    required this.emailController,
    required this.passwordController,
    required this.phoneController,
    required this.selectedAvatarFile,
    required this.selectedRole,
    required this.isAvatarLoading,
    required this.isBusy,
    required this.onAvatarTap,
    required this.onRoleSelected,
    required this.onSubmit,
    required this.onLoginTap,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          RegisterAvatarSection(
            imageFile: selectedAvatarFile,
            isLoading: isAvatarLoading,
            onTap: onAvatarTap,
          ),
          const SizedBox(height: 20),
          AppTextField(
            label: 'Ad Soyad',
            icon: Icons.person_outline,
            controller: fullNameController,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Lütfen ad ve soyadınızı giriniz';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'E-posta',
            icon: Icons.email_outlined,
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Bu alan boş bırakılamaz';
              }
              if (!RegExp(
                r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
              ).hasMatch(value)) {
                return 'Geçerli bir e-posta adresi giriniz';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Şifre',
            icon: Icons.lock_outline,
            controller: passwordController,
            obscureText: true,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Şifre alanı boş bırakılamaz';
              }
              if (value.length < 6) {
                return 'Şifre en az 6 karakter olmalıdır';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: 'Telefon',
            icon: Icons.phone_outlined,
            controller: phoneController,
            keyboardType: TextInputType.phone,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Telefon alanı boş bırakılamaz';
              }
              if (!RegExp(
                r'^(?:\+90|0)?\d{10}$',
              ).hasMatch(value)) {
                return 'Geçerli bir Türkiye telefon numarası giriniz';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          RoleSelector(
            selectedRole: selectedRole,
            onRoleSelected: onRoleSelected,
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: isBusy ? null : onSubmit,
            child: isBusy
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Kayıt Ol'),
          ),
          const SizedBox(height: 24),
          AuthRedirectFooter(
            promptText: 'Zaten hesabınız var mı?',
            actionText: 'Giriş Yap',
            onPressed: isBusy ? null : onLoginTap,
          ),
        ],
      ),
    );
  }
}
