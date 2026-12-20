import 'package:material_ui/material_ui.dart';

import 'date_picker_group.dart';
import 'days_selector.dart';
import 'dosage_selector.dart';
import 'times_selector.dart';

class MedicineFormBody extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController dosageAmountController;
  final TextEditingController customUnitController;
  final TextEditingController instructionsController;
  final String selectedDosageUnit;
  final bool isCustomDosageUnit;
  final List<int> selectedDays;
  final DateTime startDate;
  final DateTime? endDate;
  final List<TimeDosageEntry> timeEntries;
  final String currentDefaultDosage;
  final bool isEditing;
  final bool isSaving;
  final ValueChanged<String> onUnitChanged;
  final ValueChanged<bool> onCustomUnitModeChanged;
  final ValueChanged<List<int>> onDaysChanged;
  final ValueChanged<DateTime> onStartDateChanged;
  final ValueChanged<DateTime?> onEndDateChanged;
  final ValueChanged<List<TimeDosageEntry>> onTimeEntriesChanged;
  final VoidCallback onSave;

  const MedicineFormBody({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.dosageAmountController,
    required this.customUnitController,
    required this.instructionsController,
    required this.selectedDosageUnit,
    required this.isCustomDosageUnit,
    required this.selectedDays,
    required this.startDate,
    required this.endDate,
    required this.timeEntries,
    required this.currentDefaultDosage,
    required this.isEditing,
    required this.isSaving,
    required this.onUnitChanged,
    required this.onCustomUnitModeChanged,
    required this.onDaysChanged,
    required this.onStartDateChanged,
    required this.onEndDateChanged,
    required this.onTimeEntriesChanged,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTextField(
              controller: nameController,
              label: 'İlaç Adı',
              icon: Icons.medication,
              validator: (value) =>
                  value == null || value.isEmpty ? 'İlaç adı boş olamaz' : null,
            ),
            const SizedBox(height: 12),
            _buildSectionTitle(context, 'Varsayılan Dozaj'),
            const SizedBox(height: 12),
            DosageSelector(
              amountController: dosageAmountController,
              customUnitController: customUnitController,
              selectedUnit: selectedDosageUnit,
              isCustomUnit: isCustomDosageUnit,
              onUnitChanged: onUnitChanged,
              onCustomUnitModeChanged: onCustomUnitModeChanged,
            ),
            const SizedBox(height: 12),
            _buildTextField(
              controller: instructionsController,
              label: 'Talimatlar (Örn: Tok karnına)',
              icon: Icons.info,
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            _buildSectionTitle(context, 'Hangi Günler?'),
            const SizedBox(height: 8),
            DaysSelector(selectedDays: selectedDays, onChanged: onDaysChanged),
            const SizedBox(height: 12),
            DatePickerGroup(
              startDate: startDate,
              endDate: endDate,
              onStartDateChanged: onStartDateChanged,
              onEndDateChanged: onEndDateChanged,
            ),
            const SizedBox(height: 12),
            _buildSectionTitle(context, 'İlaç Saati'),
            const SizedBox(height: 8),
            TimesSelector(
              entries: timeEntries,
              defaultDosage: currentDefaultDosage,
              onChanged: onTimeEntriesChanged,
            ),
            const SizedBox(height: 12),
            _buildSaveButton(context),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
    );
  }

  Widget _buildSaveButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton(
        onPressed: isSaving ? null : onSave,
        child: isSaving
            ? SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  color: Theme.of(context).colorScheme.onPrimary,
                  strokeWidth: 2,
                ),
              )
            : Text(isEditing ? 'Güncelle' : 'Kaydet'),
      ),
    );
  }
}
