import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class RemoveMemberDialog extends StatelessWidget {
  final String fullName;
  final VoidCallback onConfirm;

  const RemoveMemberDialog({
    super.key,
    required this.fullName,
    required this.onConfirm,
  });

  static Future<void> show(
    BuildContext context, {
    required String fullName,
    required VoidCallback onConfirm,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => RemoveMemberDialog(
        fullName: fullName,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Emin misiniz?'),
      content: Text(
        '$fullName adlı kullanıcıyı ağınızdan çıkarmak istediğinize emin misiniz? Bu işlem geri alınamaz.',
      ),
      actions: [
        _cancelButton(context),
        _confirmButton(context),
      ],
    );
  }

  Widget _cancelButton(BuildContext context) {
    return TextButton(
      onPressed: () => Navigator.pop(context),
      child: const Text('Hayır'),
    );
  }

  Widget _confirmButton(BuildContext context) {
    return TextButton(
      style: AppButtonStyles.destructiveText(context),
      onPressed: () {
        Navigator.pop(context);
        onConfirm();
      },
      child: const Text('Evet, Çıkar'),
    );
  }
}
