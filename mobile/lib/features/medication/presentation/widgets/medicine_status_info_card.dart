import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/medicine_log.dart';

class MedicineStatusInfoCard extends StatelessWidget {
  final MedicineLog medication;
  final bool isFuture;
  final bool isPatient;

  const MedicineStatusInfoCard({
    super.key,
    required this.medication,
    required this.isFuture,
    required this.isPatient,
  });

  @override
  Widget build(BuildContext context) {
    final isMissed = medication.status == 2;
    final isTaken = medication.status == 1;

    final scheduledLocal = medication.scheduledAt.toLocal();
    final takenLocal = medication.takenAt?.toLocal();
    final scheduledMinute = DateTime(
      scheduledLocal.year,
      scheduledLocal.month,
      scheduledLocal.day,
      scheduledLocal.hour,
      scheduledLocal.minute,
    );
    final takenMinute = takenLocal != null
        ? DateTime(
            takenLocal.year,
            takenLocal.month,
            takenLocal.day,
            takenLocal.hour,
            takenLocal.minute,
          )
        : null;

    final isTakenLate = !isPatient &&
        isTaken &&
        takenMinute != null &&
        takenMinute.isAfter(scheduledMinute);

    String? lateText;
    if (isTakenLate) {
      final diff = takenMinute.difference(scheduledMinute);
      final hours = diff.inHours;
      final minutes = diff.inMinutes % 60;
      if (hours > 0) {
        lateText = minutes > 0 ? '$hours saat $minutes dk' : '$hours saat';
      } else {
        lateText = '$minutes dk';
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isMissed
            ? Colors.red.shade50
            : isTakenLate
                ? Colors.orange.shade50
                : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isMissed
              ? Colors.red.shade300
              : isTakenLate
                  ? Colors.orange.shade400
                  : Colors.grey.shade200,
          width: (isMissed || isTakenLate) ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isMissed
                    ? Icons.error_outline
                    : isTakenLate
                        ? Icons.schedule
                        : Icons.info_outline,
                color: isMissed
                    ? Colors.red.shade700
                    : isTakenLate
                        ? Colors.orange.shade800
                        : Theme.of(context).primaryColor,
              ),
              const SizedBox(width: 8),
              Text(
                isMissed ? 'Kaçırılan İlaç' : 'Durum Bilgisi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: isMissed
                      ? Colors.red.shade900
                      : isTakenLate
                          ? Colors.orange.shade900
                          : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            medication.status == 0
                ? (isFuture
                    ? (isPatient
                        ? 'İlaç saati henüz gelmemiştir. İlaç saati geldiğinde bu butonu kullanabilirsiniz.'
                        : 'İlaç saati henüz gelmemiştir.')
                    : (isPatient
                        ? 'İlaç henüz alınmadı. Alındı olarak işaretlemek için aşağıdaki butonu kullanabilirsiniz.'
                        : 'İlaç henüz alınmadı.'))
                : isTaken
                ? 'İlaç alındı. Alınma zamanı: ${takenLocal != null ? DateFormat('HH:mm').format(takenLocal) : '-'}'
                : (isPatient
                    ? 'Bu ilacı kaçırdınız. Eğer ilacınızı aldıysanız aşağıdaki butonu kullanarak alındı olarak işaretleyebilirsiniz.'
                    : 'İlaç saati geçirildi (Kaçırıldı).'),
            style: TextStyle(
              fontSize: 16,
              color: isMissed ? Colors.red.shade800 : Colors.grey[700],
              height: 1.5,
            ),
          ),
          if (isTakenLate && lateText != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.orange.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.shade400),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.orange.shade900,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'İlaç planlanan saatten $lateText geç alındı.',
                      style: TextStyle(
                        color: Colors.orange.shade900,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
