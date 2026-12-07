import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';

class PhoneLauncher {
  static String _sanitize(String? rawPhone) =>
      rawPhone?.trim().replaceAll(RegExp(r'[^0-9+]'), '') ?? '';

  static bool hasCallablePhone(String? rawPhone) =>
      _sanitize(rawPhone).isNotEmpty;

  static Future<void> callPhone(BuildContext context, String? rawPhone) async {
    final phone = rawPhone?.trim() ?? '';
    final sanitized = _sanitize(rawPhone);
    if (phone.isEmpty || sanitized.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Telefon numarası bulunamadı.'),
          ),
        );
      }
      return;
    }

    final uri = Uri(scheme: 'tel', path: sanitized);
    var launched = false;
    try {
      if (await canLaunchUrl(uri)) {
        launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      launched = false;
    }

    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Bu cihazda arama başlatılamadı: $phone'),
          action: SnackBarAction(
            label: 'Kopyala',
            onPressed: () => Clipboard.setData(ClipboardData(text: phone)),
          ),
        ),
      );
    }
  }

  static Future<void> confirmAndCallPhone(
    BuildContext context, {
    required String personName,
    String? relationship,
    required String? rawPhone,
  }) async {
    if (!hasCallablePhone(rawPhone)) {
      await callPhone(context, rawPhone);
      return;
    }

    final titleText = (relationship != null && relationship.trim().isNotEmpty)
        ? '$personName (${relationship.trim()})'
        : personName;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          titleText,
          style: TextStyle(
            fontSize: Theme.of(context).textTheme.headlineMedium?.fontSize,
          ),
        ),
        content: Text(
          '$personName aransın mı?',
          style: TextStyle(
            fontSize: Theme.of(context).textTheme.titleLarge?.fontSize,
          ),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('İptal'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  style: AppButtonStyles.successElevated(dialogContext),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  icon: const Icon(Icons.phone_rounded),
                  label: const Text('Ara'),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await callPhone(context, rawPhone);
    }
  }
}
