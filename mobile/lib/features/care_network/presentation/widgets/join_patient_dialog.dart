import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';

class JoinPatientDialog extends StatefulWidget {
  final void Function(String inviteCode, String relationship) onJoin;

  const JoinPatientDialog({super.key, required this.onJoin});

  static Future<void> show(
    BuildContext context, {
    required void Function(String inviteCode, String relationship) onJoin,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => JoinPatientDialog(onJoin: onJoin),
    );
  }

  @override
  State<JoinPatientDialog> createState() => _JoinPatientDialogState();
}

class _JoinPatientDialogState extends State<JoinPatientDialog> {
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

  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  String _selectedRelationship = 'Oğlu';

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: const Text('Yeni Hastaya Bağlan'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Hastanın oluşturduğu 6 haneli davet kodunu girerek onun takip ekibine katılın.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _codeController,
                maxLength: 6,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                  color: theme.colorScheme.primary,
                ),
                textAlign: TextAlign.center,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  TextInputFormatter.withFunction(
                    (oldVal, newVal) =>
                        newVal.copyWith(text: newVal.text.toUpperCase()),
                  ),
                ],
                decoration: const InputDecoration(
                  labelText: 'Davet Kodu',
                  counterText: '',
                  prefixIcon: Icon(Icons.vpn_key),
                ),
                validator: (value) {
                  if (value == null || value.trim().length != 6) {
                    return 'Lütfen 6 haneli davet kodunu girin';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedRelationship,
                items: _relationships.map((relation) {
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
            ],
          ),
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
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                style: AppButtonStyles.mediumElevated(
                  context,
                  borderRadius: AppRadius.lg,
                ),
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    Navigator.pop(context);
                    widget.onJoin(
                      _codeController.text.trim(),
                      _selectedRelationship,
                    );
                  }
                },
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Bağlan', maxLines: 1, softWrap: false),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
