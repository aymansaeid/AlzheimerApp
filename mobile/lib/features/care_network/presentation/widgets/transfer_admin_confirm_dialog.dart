import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class TransferAdminConfirmDialog extends StatelessWidget {
  final VoidCallback onConfirm;

  const TransferAdminConfirmDialog({super.key, required this.onConfirm});

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onConfirm,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => TransferAdminConfirmDialog(onConfirm: onConfirm),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Emin misiniz?'),
      content: const Text(
        'Yöneticilik yetkilerini devrederseniz, bu hastanın ayarlarını bir daha değiştiremezsiniz ve kimseyi takımdan çıkaramazsınız.',
      ),
      actions: [
        Row(
          children: [
            Expanded(child: _cancelButton(context)),
            const SizedBox(width: 12),
            Expanded(child: _confirmButton(context)),
          ],
        ),
      ],
    );
  }

  Widget _cancelButton(BuildContext context) {
    return OutlinedButton(
      style: AppButtonStyles.mediumOutlined(
        context,
        borderRadius: AppRadius.lg,
      ),
      onPressed: () => Navigator.pop(context),
      child: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('İptal', maxLines: 1, softWrap: false),
      ),
    );
  }

  Widget _confirmButton(BuildContext context) {
    return ElevatedButton(
      style: AppButtonStyles.mediumElevated(
        context,
        borderRadius: AppRadius.lg,
      ),
      onPressed: () {
        Navigator.pop(context);
        onConfirm();
      },
      child: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Onayla', maxLines: 1, softWrap: false),
      ),
    );
  }
}
