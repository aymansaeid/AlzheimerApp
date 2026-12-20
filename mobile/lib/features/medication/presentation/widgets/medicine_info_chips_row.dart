import 'package:material_ui/material_ui.dart';

import 'medicine_info_chip.dart';

class MedicineInfoChipsRow extends StatelessWidget {
  final String dosage;
  final String dateText;
  final String timeText;

  const MedicineInfoChipsRow({
    super.key,
    required this.dosage,
    required this.dateText,
    required this.timeText,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        _dosageChip(),
        _dateChip(),
        _timeChip(),
      ],
    );
  }

  Widget _dosageChip() {
    return MedicineInfoChip(
      icon: Icons.science,
      label: 'Dozaj',
      value: dosage,
    );
  }

  Widget _dateChip() {
    return MedicineInfoChip(
      icon: Icons.calendar_today,
      label: 'Tarih',
      value: dateText,
    );
  }

  Widget _timeChip() {
    return MedicineInfoChip(
      icon: Icons.access_time,
      label: 'Saat',
      value: timeText,
    );
  }
}
