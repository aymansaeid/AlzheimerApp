import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection.dart';
import '../../../medication/domain/entities/medicine_log.dart';
import '../../../medication/domain/usecases/get_daily_logs_usecase.dart';
import '../../domain/entities/alert_entity.dart';
import '../../domain/usecases/mark_alert_as_read.dart';
import '../bloc/alert_bloc.dart';

class AlertTapNavigator {
  const AlertTapNavigator._();

  static Future<void> handleTap(
    BuildContext context, {
    required AlertEntity alert,
    required String fallbackPatientId,
    required bool isPrimaryAdmin,
  }) async {
    final targetPatientId = alert.patientId.isNotEmpty
        ? alert.patientId
        : fallbackPatientId;

    if (alert.isSafeZoneAlert ||
        alert.isEmergencyAlert ||
        alert.isLocationLostAlert) {
      if (!alert.isRead) {
        unawaited(getIt<MarkAlertAsRead>()(alert.id));
      }
      context.goNamed(
        'caregiver_map',
        queryParameters: {'patientId': targetPatientId},
      );
      return;
    }

    if (alert.isMedicationAlert) {
      await _handleMedicationAlertTap(
        context,
        alert: alert,
        targetPatientId: targetPatientId,
        isPrimaryAdmin: isPrimaryAdmin,
      );
      return;
    }

    if (!alert.isRead) {
      context.read<AlertBloc>().add(MarkAlertReadRequested(alert.id));
    }
  }

  static Future<void> _handleMedicationAlertTap(
    BuildContext context, {
    required AlertEntity alert,
    required String targetPatientId,
    required bool isPrimaryAdmin,
  }) async {
    // Gece yarısı geçişlerinde (ör. 15 Aralık 23:00 dozu için 16 Aralık 00:00'da
    // bildirim gelmesi) alert.referenceId dolu olsa bile sentAt tarihi ertesi günü
    // gösterir. Bu yüzden her zaman aday günler üzerinden gerçek MedicineLog
    // kaydını çözümleyip o logun kendi scheduledAt tarihini kullanıyoruz.
    final candidateDates = buildCandidateDates(alert.sentAt, alert.message);
    final matchedLog = await _resolveMedicationLog(
      targetPatientId,
      alert,
      candidateDates,
    );
    if (!context.mounted) return;

    if (matchedLog != null) {
      final logDateParam = _formatDateParam(matchedLog.scheduledAt.toLocal());
      _openMedicationDetail(
        context,
        alert: alert,
        logId: matchedLog.id,
        targetPatientId: targetPatientId,
        isPrimaryAdmin: isPrimaryAdmin,
        dateParam: logDateParam,
        extra: matchedLog,
      );
      return;
    }

    // Aday günlerde log bulunamazsa, referenceId mevcutsa mevcut günle detay
    // ekranına gitmek yerine güvenli fallback olarak ilaç listesine yönlendir.
    if (!alert.isRead) {
      unawaited(getIt<MarkAlertAsRead>()(alert.id));
    }
    context.goNamed(
      'caregiver_medications',
      queryParameters: {'date': _formatDateParam(candidateDates.first)},
    );
  }

  static void _openMedicationDetail(
    BuildContext context, {
    required AlertEntity alert,
    required String logId,
    required String targetPatientId,
    required bool isPrimaryAdmin,
    required String dateParam,
    MedicineLog? extra,
  }) {
    if (!alert.isRead) {
      context.read<AlertBloc>().add(MarkAlertReadRequested(alert.id));
    }
    context.pushNamed(
      'notification_medication_detail',
      pathParameters: {'id': logId},
      queryParameters: {
        'patientId': targetPatientId,
        'isPrimaryAdmin': isPrimaryAdmin.toString(),
        'date': dateParam,
      },
      extra: extra,
    );
  }

  /// Bildirim mesajındaki doz saatini (`HH:mm`) bildirim gönderim saatiyle
  /// (`sentAt`) karşılaştırarak sorgulanacak günleri öncelik sırasına koyar.
  ///
  /// Doz saati gönderim saatinden büyükse (ör. 23:00 > 00:00), doz bir önceki
  /// güne ait olduğundan önce `sentAt - 1 gün`, ardından `sentAt` kontrol edilir.
  @visibleForTesting
  static List<DateTime> buildCandidateDates(DateTime sentAt, String message) {
    final sentLocal = sentAt.toLocal();
    final previousDay = sentLocal.subtract(const Duration(days: 1));
    final targetTime = _extractTimeFromMessage(message);

    if (targetTime != null) {
      final sentMinutes = sentLocal.hour * 60 + sentLocal.minute;
      final targetMinutes = _parseHmToMinutes(targetTime);
      if (targetMinutes != null && targetMinutes > sentMinutes) {
        return [previousDay, sentLocal];
      }
    }

    return [sentLocal, previousDay];
  }

  static Future<MedicineLog?> _resolveMedicationLog(
    String targetPatientId,
    AlertEntity alert,
    List<DateTime> candidateDates,
  ) async {
    if (targetPatientId.isEmpty) return null;

    for (final candidateDate in candidateDates) {
      final result = await getIt<GetDailyLogsUseCase>()(
        targetPatientId,
        candidateDate,
      );

      final matched = result.fold<MedicineLog?>(
        (_) => null,
        (logs) => selectMatchingLog(
          logs,
          message: alert.message,
          referenceId: alert.referenceId,
        ),
      );

      if (matched != null) return matched;
    }

    return null;
  }

  /// Verilen günlük log listesinden bildirimle eşleşen en uygun `MedicineLog`
  /// kaydını öncelik sırasına göre seçer.
  @visibleForTesting
  static MedicineLog? selectMatchingLog(
    List<MedicineLog> logs, {
    required String message,
    String? referenceId,
  }) {
    if (logs.isEmpty) return null;

    final lowerMessage = message.toLowerCase();
    final targetTime = _extractTimeFromMessage(message);

    bool matchesName(MedicineLog log) =>
        log.medicineName.isNotEmpty &&
        lowerMessage.contains(log.medicineName.toLowerCase());

    bool matchesTime(MedicineLog log) {
      if (targetTime == null) return false;
      return _formatHm(log.scheduledAt.toLocal()) == targetTime ||
          _formatHm(log.scheduledAt) == targetTime;
    }

    // 1. Öncelik: Backend'den gelen referenceId doğrudan MedicineLog.id ise.
    if (referenceId != null && referenceId.isNotEmpty) {
      for (final log in logs) {
        if (log.id == referenceId) return log;
      }
    }

    // 2. Öncelik: İlaç (medicineId veya isim) + doz saati tam eşleşmesi.
    for (final log in logs) {
      final sameMedicine =
          (referenceId != null &&
              referenceId.isNotEmpty &&
              log.medicineId == referenceId) ||
          matchesName(log);
      if (sameMedicine && matchesTime(log)) return log;
    }

    // 3. Öncelik: Doz saati + kaçırıldı (status == 2) durumu.
    if (targetTime != null) {
      for (final log in logs) {
        if (matchesTime(log) && log.status == 2) return log;
      }
    }

    // 4. Öncelik: Saat bilgisi yoksa isim eşleşmesi; varsa saat eşleşmesi.
    if (targetTime == null) {
      for (final log in logs) {
        if (matchesName(log)) return log;
      }
    } else {
      for (final log in logs) {
        if (matchesTime(log)) return log;
      }
    }

    return null;
  }

  static String? _extractTimeFromMessage(String message) {
    return RegExp(r'\b(\d{2}:\d{2})\b').firstMatch(message)?.group(1);
  }

  static int? _parseHmToMinutes(String hm) {
    final parts = hm.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return hour * 60 + minute;
  }

  static String _formatDateParam(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  static String _formatHm(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
