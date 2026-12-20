import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class DeleteAllAlertsDialog extends StatelessWidget {
  const DeleteAllAlertsDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (_) => const DeleteAllAlertsDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tüm Bildirimleri Sil'),
      content: const Text(
        'Tüm bildirimler listenizden silinecektir. Bu işlem yalnızca sizin görünümünüzü etkiler.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('İptal'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: AppButtonStyles.destructiveText(context),
          child: const Text('Tümünü Sil'),
        ),
      ],
    );
  }
}
