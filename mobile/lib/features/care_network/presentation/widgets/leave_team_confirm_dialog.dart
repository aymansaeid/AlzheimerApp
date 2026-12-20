import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';

class LeaveTeamConfirmDialog extends StatelessWidget {
  final String patientName;
  final VoidCallback onConfirm;

  const LeaveTeamConfirmDialog({
    super.key,
    required this.patientName,
    required this.onConfirm,
  });

  static Future<void> show(
    BuildContext context, {
    required String patientName,
    required VoidCallback onConfirm,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => LeaveTeamConfirmDialog(
        patientName: patientName,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: const Text('Takımdan Ayrıl'),
      content: Text(
        '$patientName adlı hastanın takip ekibinden ayrılmak istediğinize emin misiniz?',
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: AppButtonStyles.mediumOutlined(
                  context,
                  borderRadius: AppRadius.lg,
                ),
                onPressed: () => Navigator.pop(context),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('İptal', maxLines: 1, softWrap: false),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                style: AppButtonStyles.mediumElevated(
                  context,
                  backgroundColor: colorScheme.error,
                  foregroundColor: colorScheme.onError,
                  borderRadius: AppRadius.lg,
                ),
                onPressed: () {
                  Navigator.pop(context);
                  onConfirm();
                },
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Evet, Ayrıl', maxLines: 1, softWrap: false),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
