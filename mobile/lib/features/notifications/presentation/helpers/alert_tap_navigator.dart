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
    final dateParam = _formatDateParam(alert.sentAt.toLocal());
    final refId = alert.referenceId;

    if (refId != null && refId.isNotEmpty) {
      _openMedicationDetail(
        context,
        alert: alert,
        logId: refId,
        targetPatientId: targetPatientId,
        isPrimaryAdmin: isPrimaryAdmin,
        dateParam: dateParam,
      );
      return;
    }

    final matchedLog = await _resolveMedicationLog(targetPatientId, alert);
    if (!context.mounted) return;

    if (matchedLog != null) {
      _openMedicationDetail(
        context,
        alert: alert,
        logId: matchedLog.id,
        targetPatientId: targetPatientId,
        isPrimaryAdmin: isPrimaryAdmin,
        dateParam: dateParam,
        extra: matchedLog,
      );
    } else {
      if (!alert.isRead) {
        unawaited(getIt<MarkAlertAsRead>()(alert.id));
      }
      context.goNamed(
        'caregiver_medications',
        queryParameters: {'date': dateParam},
      );
    }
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

  static Future<MedicineLog?> _resolveMedicationLog(
    String targetPatientId,
    AlertEntity alert,
  ) async {
    if (targetPatientId.isEmpty) return null;

    final result = await getIt<GetDailyLogsUseCase>()(
      targetPatientId,
      alert.sentAt,
    );

    return result.fold((_) => null, (logs) {
      if (logs.isEmpty) return null;

      final lowerMessage = alert.message.toLowerCase();
      final targetTime = RegExp(r'\b(\d{2}:\d{2})\b')
          .firstMatch(alert.message)
          ?.group(1);

      bool matchesName(MedicineLog log) =>
          log.medicineName.isNotEmpty &&
          lowerMessage.contains(log.medicineName.toLowerCase());

      bool matchesTime(MedicineLog log) {
        if (targetTime == null) return false;
        return _formatHm(log.scheduledAt.toLocal()) == targetTime ||
            _formatHm(log.scheduledAt) == targetTime;
      }

      for (final log in logs) {
        if (matchesName(log) && matchesTime(log)) return log;
      }
      for (final log in logs) {
        if (matchesName(log)) return log;
      }
      if (targetTime != null) {
        for (final log in logs) {
          if (matchesTime(log) && log.status == 2) return log;
        }
        for (final log in logs) {
          if (matchesTime(log)) return log;
        }
      }
      return null;
    });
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
