import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';

class ProfileActionButtons extends StatelessWidget {
  final VoidCallback? onEditProfile;
  final VoidCallback? onLogout;
  final bool isLoggingOut;

  const ProfileActionButtons({
    super.key,
    required this.onEditProfile,
    required this.onLogout,
    this.isLoggingOut = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onEditProfile,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Profili Düzenle'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isLoggingOut ? null : onLogout,
              style: AppButtonStyles.destructiveElevated(context),
              child: isLoggingOut
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).colorScheme.onError,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout_rounded),
                        SizedBox(width: 8),
                        Text('Çıkış Yap'),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
