import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/widgets/tab_scroll_to_top_scope.dart';

import '../../domain/entities/medicine_log.dart';
import 'medication_card.dart';

class MedicineDailyListView extends StatelessWidget {
  final List<MedicineLog> medicines;
  final bool isCaregiver;
  final ValueChanged<MedicineLog> onMedicationTap;
  final ValueChanged<MedicineLog> onMarkAsTaken;

  const MedicineDailyListView({
    super.key,
    required this.medicines,
    required this.isCaregiver,
    required this.onMedicationTap,
    required this.onMarkAsTaken,
  });

  @override
  Widget build(BuildContext context) {
    final sortedMedicines = List<MedicineLog>.from(medicines)
      ..sort((a, b) {
        if (a.status == 1 && b.status != 1) return 1;
        if (a.status != 1 && b.status == 1) return -1;
        return a.scheduledAt.toLocal().compareTo(b.scheduledAt.toLocal());
      });

    return TabScrollToTopListener(
      builder: (context, scrollController) => ListView.builder(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: sortedMedicines.length,
        itemBuilder: (context, index) {
          final medication = sortedMedicines[index];
          return MedicationCard(
            medication: medication,
            isPatient: !isCaregiver,
            onTap: () => onMedicationTap(medication),
            onMarkAsTaken: () => onMarkAsTaken(medication),
          );
        },
      ),
    );
  }
}
