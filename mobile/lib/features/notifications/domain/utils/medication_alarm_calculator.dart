import 'dart:convert';
import 'package:timezone/timezone.dart' as tz;
import '../../../medication/domain/entities/medicine.dart';

/// Planlanan yerel ilaç alarmının tekrarlanma sıklığını tanımlar.
enum MedicationAlarmRepeatMode {
  /// Yalnızca belirtilen tarihte bir kez tetiklenir (ör. son gün veya ileri tarihli başlangıç).
  none,

  /// Her gün aynı saat ve dakikada tekrarlanır.
  daily,

  /// Her hafta aynı gün, saat ve dakikada tekrarlanır.
  weekly,
}

/// İşletim sisteminde zamanlanmaya hazır, hesaplanmış tek bir ilaç alarmı kaydıdır.
class PlannedMedicationAlarm {
  /// Alarmın deterministik 31-bit pozitif yerel bildirim kimliği.
  final int id;

  /// Alarmın bağlı olduğu ilacın benzersiz kimliği.
  final String medicineId;

  /// Dozun planlanan saati (`HH:mm`).
  final String scheduleTime;

  /// Haftalık tekrar eden alarmlarda haftanın günü (`1`: Pazartesi .. `7`: Pazar).
  final int? weekday;

  /// Alarmın ilk tetikleneceği yerel saat dilimli zaman damgası.
  final tz.TZDateTime scheduledDate;

  /// Alarmın tek seferlik, günlük veya haftalık tekrar modu.
  final MedicationAlarmRepeatMode repeatMode;

  /// Bildirim başlığı.
  final String title;

  /// Doz ve talimat içeren bildirim gövde metni.
  final String body;

  /// Bildirime tıklandığında okunacak JSON formatındaki payload verisi.
  final String payloadJson;

  /// Hesaplanmış alarm kaydını tüm alanlarıyla oluşturur.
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

/// Verilen [medicineId] ve zamanlama [key] çiftinden deterministik, pozitif
/// 31-bit bir bildirim kimliği üretir.
///
/// FNV-1a hash algoritması sayesinde uygulama yeniden başlasa bile aynı ilaç
/// dozu her zaman aynı ID'yi alır; böylece diff tabanlı senkronizasyon mevcut
/// alarmları gereksiz yere iptal edip yeniden kurmaz.
int generateMedicationAlarmId(String medicineId, String key) {
  final input = '$medicineId-$key';
  // 32-bit FNV-1a offset basis başlangıç değeri.
  var hash = 0x811c9dc5;
  for (final codeUnit in input.codeUnits) {
    hash ^= codeUnit;
    // FNV asal çarpanıyla karıştırıp Android int32 pozitif sınırında (0x7fffffff) tut.
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash == 0 ? 1 : hash;
}

/// Verilen [medications] listesinden [now] anına ve [location] saat dilimine
/// göre zamanlanacak tüm aktif ilaç alarmlarını hesaplar.
///
/// Pasif veya bitiş tarihi geçmiş ilaçları eler; haftanın günleri boşsa veya
/// 7 günün tamamını kapsıyorsa günlük, belirli günler seçiliyse haftalık alarm
/// planlar. Saati geçmiş dozları bir sonraki güne/haftaya kaydırır; başlangıç
/// ileri bir tarihteyse veya bir sonraki tekrar bitiş tarihini aşıyorsa
/// [MedicationAlarmRepeatMode.none] moduna düşürür.
List<PlannedMedicationAlarm> calculateMedicationAlarms({
  required List<Medicine> medications,
  required tz.TZDateTime now,
  required tz.Location location,
}) {
  final todayDate = DateTime(now.year, now.month, now.day);
  final planned = <PlannedMedicationAlarm>[];

  for (final med in medications) {
    if (!med.isActive) continue;

    // İlaç başlangıç ve opsiyonel bitiş tarihlerini gün hassasiyetine indirge.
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

    // Geçerli gün numaralarını (1-7) tekilleştirip sırala.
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
        // Bugünkü saat geçmişse ilk tetiklemeyi yarına kaydır.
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

        // Başlangıç gelecekteyse veya yarın bitiş tarihini aşıyorsa tek seferlik kur.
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
          // Hedef haftanın gününe kaç gün kaldığını modulo 7 ile bul.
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
          // Bu haftaki saat geçmişse bir sonraki haftaya kaydır.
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

          // 1 haftadan uzak veya gelecek hafta bitişi aşan alarmları tek seferlik kur.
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

/// Yerel alarm bildirimiyle birlikte saklanacak JSON payload dizgesini üretir.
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
