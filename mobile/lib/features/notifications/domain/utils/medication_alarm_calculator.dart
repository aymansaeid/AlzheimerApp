import 'dart:convert';
import 'package:timezone/timezone.dart' as tz;
import '../../../medication/domain/entities/medicine.dart';

enum MedicationAlarmRepeatMode { none, daily, weekly }

class PlannedMedicationAlarm {
  final int id;
  final String medicineId;
  final String scheduleTime;
  final int? weekday;
  final tz.TZDateTime scheduledDate;
  final MedicationAlarmRepeatMode repeatMode;
  final String title;
  final String body;
  final String payloadJson;

  const PlannedMedicationAlarm({
    required this.id,
    required this.medicineId,
    required this.scheduleTime,
    this.weekday,
    required this.scheduledDate,
    required this.repeatMode,
    required this.title,
    required this.body,
    required this.payloadJson,
  });
}

int generateMedicationAlarmId(String medicineId, String key) {
  final input = '$medicineId-$key';
  var hash = 0x811c9dc5;
  for (final codeUnit in input.codeUnits) {
    hash ^= codeUnit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash == 0 ? 1 : hash;
}

List<PlannedMedicationAlarm> calculateMedicationAlarms({
  required List<Medicine> medications,
  required tz.TZDateTime now,
  required tz.Location location,
}) {
  final todayDate = DateTime(now.year, now.month, now.day);
  final planned = <PlannedMedicationAlarm>[];

  for (final med in medications) {
    if (!med.isActive) continue;

    final startLocal = med.startDate.toLocal();
    final startDay = DateTime(
      startLocal.year,
      startLocal.month,
      startLocal.day,
    );
    final endLocal = med.endDate?.toLocal();
    final endDay = endLocal != null
        ? DateTime(endLocal.year, endLocal.month, endLocal.day)
        : null;

    if (endDay != null && endDay.isBefore(todayDate)) {
      continue;
    }

    final instr = med.instructions?.trim() ?? '';
    final title = '💊 İlaç Vakti: ${med.name}';

    final validDays =
        med.daysOfWeek.where((d) => d >= 1 && d <= 7).toSet().toList()..sort();
    final isDaily = validDays.isEmpty || validDays.length == 7;
    final baseDay = startDay.isAfter(todayDate) ? startDay : todayDate;

    for (final time in med.effectiveScheduleTimes) {
      final timeDosage = med.dosageForTime(time);
      final body = timeDosage.isNotEmpty
          ? '$timeDosage alma zamanı. $instr'.trim()
          : 'İlacınızı alma zamanı. $instr'.trim();
      final parts = time.trim().split(':');
      if (parts.length < 2) continue;

      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null ||
          minute == null ||
          hour < 0 ||
          hour > 23 ||
          minute < 0 ||
          minute > 59) {
        continue;
      }

      if (isDaily) {
        var scheduled = tz.TZDateTime(
          location,
          baseDay.year,
          baseDay.month,
          baseDay.day,
          hour,
          minute,
        );
        if (!scheduled.isAfter(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }

        final scheduledDay = DateTime(
          scheduled.year,
          scheduled.month,
          scheduled.day,
        );
        if (endDay != null && scheduledDay.isAfter(endDay)) {
          continue;
        }

        final bool endsBeforeNext =
            endDay != null &&
            scheduledDay.add(const Duration(days: 1)).isAfter(endDay);
        final repeatMode = (startDay.isAfter(todayDate) || endsBeforeNext)
            ? MedicationAlarmRepeatMode.none
            : MedicationAlarmRepeatMode.daily;

        planned.add(
          PlannedMedicationAlarm(
            id: generateMedicationAlarmId(med.id, time),
            medicineId: med.id,
            scheduleTime: time,
            scheduledDate: scheduled,
            repeatMode: repeatMode,
            title: title,
            body: body,
            payloadJson: _encodePayload(
              medicineId: med.id,
              scheduleTime: time,
              scheduledDate: scheduled,
              repeatMode: repeatMode,
            ),
          ),
        );
      } else {
        for (final weekday in validDays) {
          final daysUntil = (weekday - baseDay.weekday) % 7;
          final candidateDay = baseDay.add(Duration(days: daysUntil));
          var scheduled = tz.TZDateTime(
            location,
            candidateDay.year,
            candidateDay.month,
            candidateDay.day,
            hour,
            minute,
          );
          if (!scheduled.isAfter(now)) {
            scheduled = scheduled.add(const Duration(days: 7));
          }

          final scheduledDay = DateTime(
            scheduled.year,
            scheduled.month,
            scheduled.day,
          );
          if (endDay != null && scheduledDay.isAfter(endDay)) {
            continue;
          }

          final bool isMoreThanOneWeekAway =
              scheduled.difference(now) >= const Duration(days: 7);
          final bool endsBeforeNextWeek =
              endDay != null &&
              scheduledDay.add(const Duration(days: 7)).isAfter(endDay);
          final repeatMode = (isMoreThanOneWeekAway || endsBeforeNextWeek)
              ? MedicationAlarmRepeatMode.none
              : MedicationAlarmRepeatMode.weekly;

          planned.add(
            PlannedMedicationAlarm(
              id: generateMedicationAlarmId(med.id, '$time-d$weekday'),
              medicineId: med.id,
              scheduleTime: time,
              weekday: weekday,
              scheduledDate: scheduled,
              repeatMode: repeatMode,
              title: title,
              body: body,
              payloadJson: _encodePayload(
                medicineId: med.id,
                scheduleTime: time,
                weekday: weekday,
                scheduledDate: scheduled,
                repeatMode: repeatMode,
              ),
            ),
          );
        }
      }
    }
  }

  return planned;
}

String _encodePayload({
  required String medicineId,
  required String scheduleTime,
  int? weekday,
  required tz.TZDateTime scheduledDate,
  required MedicationAlarmRepeatMode repeatMode,
}) {
  final formattedDate =
      '${scheduledDate.year}-${scheduledDate.month.toString().padLeft(2, '0')}-${scheduledDate.day.toString().padLeft(2, '0')}T${scheduledDate.hour.toString().padLeft(2, '0')}:${scheduledDate.minute.toString().padLeft(2, '0')}';
  return jsonEncode({
    'type': 'MED_REMINDER',
    'medicineId': medicineId,
    'scheduleTime': scheduleTime,
    'weekday': ?weekday,
    'repeat': repeatMode.name,
    'scheduledDate': formattedDate,
  });
}
