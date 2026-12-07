import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/caregiver_setup/caregiver_setup_bloc.dart';
import '../bloc/caregiver_setup/caregiver_setup_event.dart';

class CaregiverInviteForm extends StatefulWidget {
  const CaregiverInviteForm({super.key});

  @override
  State<CaregiverInviteForm> createState() => _CaregiverInviteFormState();
}

class _CaregiverInviteFormState extends State<CaregiverInviteForm> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  String _selectedRelationship = 'Oğlu';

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

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      context.read<CaregiverSetupBloc>().add(
        AcceptInvite(
          code: _codeController.text.trim(),
          relationship: _selectedRelationship,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _codeController,
            maxLength: 6,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: 8,
              color: theme.colorScheme.primary,
            ),
            textAlign: TextAlign.center,
            keyboardType: TextInputType.text,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              TextInputFormatter.withFunction(
                (oldVal, newVal) =>
                    newVal.copyWith(text: newVal.text.toUpperCase()),
              ),
            ],
            decoration: const InputDecoration(
              labelText: 'Davet Kodu (6 Hane)',
              counterText: '',
              prefixIcon: Icon(Icons.vpn_key),
            ),
            validator: (value) {
              if (value == null || value.trim().length != 6) {
                return 'Lütfen 6 haneli davet kodunu eksiksiz girin';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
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
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: _submit,
            child: const Text('Hastaya Bağlan'),
          ),
        ],
      ),
    );
  }
}
