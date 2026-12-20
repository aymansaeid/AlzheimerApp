import 'package:material_ui/material_ui.dart';
import '../../../../core/theme/app_theme.dart';

class EditRelationshipDialog extends StatefulWidget {
  final String? currentRelationship;
  final ValueChanged<String> onSave;

  const EditRelationshipDialog({
    super.key,
    required this.currentRelationship,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    String? currentRelationship,
    required ValueChanged<String> onSave,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => EditRelationshipDialog(
        currentRelationship: currentRelationship,
        onSave: onSave,
      ),
    );
  }

  @override
  State<EditRelationshipDialog> createState() => _EditRelationshipDialogState();
}

class _EditRelationshipDialogState extends State<EditRelationshipDialog> {
  static const List<String> _relationships = [
    'Oğlu',
    'Kızı',
    'Eşi',
    'Kardeşi',
    'Torunu',
    'Bakıcısı',
    'Hemşiresi',
    'Doktoru',
    'Diğer',
  ];

  late final List<String> _items;
  late String _selectedRelationship;

  @override
  void initState() {
    super.initState();
    _items = List<String>.from(_relationships);
    final current = widget.currentRelationship?.trim();
    if (current != null && current.isNotEmpty) {
      if (!_items.contains(current)) {
        _items.insert(0, current);
      }
      _selectedRelationship = current;
    } else {
      _selectedRelationship = _relationships.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yakınlık Bilgisini Düzenle'),
      content: DropdownButtonFormField<String>(
        initialValue: _selectedRelationship,
        items: _items.map((relation) {
          return DropdownMenuItem<String>(
            value: relation,
            child: Text(relation),
          );
        }).toList(),
        onChanged: (val) {
          if (val != null) {
            setState(() {
              _selectedRelationship = val;
            });
          }
        },
        decoration: const InputDecoration(
          labelText: 'Yakınlık Derecesi',
          prefixIcon: Icon(Icons.people),
        ),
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
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: ElevatedButton(
                style: AppButtonStyles.mediumElevated(
                  context,
                  borderRadius: AppRadius.lg,
                ),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onSave(_selectedRelationship);
                },
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Kaydet', maxLines: 1, softWrap: false),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
