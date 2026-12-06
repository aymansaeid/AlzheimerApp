import 'package:material_ui/material_ui.dart';

class PermissionDeniedDialog extends StatelessWidget {
  final VoidCallback onOpenSettings;
  final String title;
  final String message;

  const PermissionDeniedDialog({
    super.key,
    required this.onOpenSettings,
    this.title = 'Galeri İzni Gerekli',
    this.message =
        'Gönderinize fotoğraf ekleyebilmek için uygulamanın galeriye erişim iznine ihtiyacı var. Ayarlardan izni açabilirsiniz.',
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            onOpenSettings();
          },
          child: const Text('Ayarlara Git'),
        ),
      ],
    );
  }
}
