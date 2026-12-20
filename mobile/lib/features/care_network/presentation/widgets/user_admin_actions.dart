import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class UserAdminActions extends StatelessWidget {
  final VoidCallback onTransferAdmin;
  final VoidCallback onRemoveMember;

  const UserAdminActions({
    super.key,
    required this.onTransferAdmin,
    required this.onRemoveMember,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _transferAdminButton(),
        const SizedBox(height: 12),
        _removeMemberButton(context),
      ],
    );
  }

  Widget _transferAdminButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTransferAdmin,
        icon: const Icon(Icons.admin_panel_settings),
        label: const Text('Yönetici Yap'),
      ),
    );
  }

  Widget _removeMemberButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        style: AppButtonStyles.destructiveOutlined(context),
        onPressed: onRemoveMember,
        child: const Text('Bağlantıyı Kes'),
      ),
    );
  }
}
