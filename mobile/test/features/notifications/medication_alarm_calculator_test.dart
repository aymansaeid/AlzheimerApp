import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/medication/domain/entities/medicine.dart';
import 'package:mobile/features/notifications/domain/utils/medication_alarm_calculator.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

void main() {
  late tz.Location istanbul;

  setUpAll(() {
    tz.initializeTimeZones();
    istanbul = tz.getLocation('Europe/Istanbul');
  });

  Medicine makeMedicine({
    String id = 'med-1',
    List<String> scheduleTimes = const ['17:00:00'],
    List<int> daysOfWeek = const [],
    DateTime? startDate,
    DateTime? endDate,
    bool isActive = true,
  }) {
    return Medicine(
      id: id,
      patientId: 'patient-1',
      name: 'Aspirin',
      dosage: '1 tablet',
      instructions: 'Tok karnına',
      scheduleTimes: scheduleTimes,
      daysOfWeek: daysOfWeek,
      startDate: startDate ?? DateTime(2026, 11, 1),
      endDate: endDate,
      isActive: isActive,
    );
  }

  group('calculateMedicationAlarms', () {
    test('schedules today at 17:00 when before 17:00, tomorrow when after', () {
      final med = makeMedicine(scheduleTimes: const ['17:00:00']);

      final before = tz.TZDateTime(istanbul, 2026, 11, 29, 14, 0);
      final alarmsBefore = calculateMedicationAlarms(
        medications: [med],
        now: before,
        location: istanbul,
      );
      expect(alarmsBefore, hasLength(1));
      expect(alarmsBefore.first.scheduledDate.day, 29);
      expect(alarmsBefore.first.scheduledDate.hour, 17);
      expect(alarmsBefore.first.repeatMode, MedicationAlarmRepeatMode.daily);

      final after = tz.TZDateTime(istanbul, 2026, 11, 29, 17, 5);
      final alarmsAfter = calculateMedicationAlarms(
        medications: [med],
        now: after,
        location: istanbul,
      );
      expect(alarmsAfter, hasLength(1));
      expect(alarmsAfter.first.scheduledDate.day, 30);
      expect(alarmsAfter.first.scheduledDate.hour, 17);
      expect(alarmsAfter.first.repeatMode, MedicationAlarmRepeatMode.daily);
    });

    test('schedules separate weekly alarms for specific daysOfWeek', () {
      // 2026-11-29 is Sunday (weekday == 7)
      final now = tz.TZDateTime(istanbul, 2026, 11, 29, 10, 0);
      final med = makeMedicine(
        scheduleTimes: const ['17:00:00'],
        daysOfWeek: const [DateTime.monday, DateTime.thursday],
      );

      final alarms = calculateMedicationAlarms(
        medications: [med],
        now: now,
        location: istanbul,
      );

      expect(alarms, hasLength(2));
      expect(alarms[0].id, isNot(alarms[1].id));
      expect(alarms[0].weekday, DateTime.monday);
      expect(alarms[0].scheduledDate.day, 30); // Nov 30 is Monday
      expect(alarms[0].repeatMode, MedicationAlarmRepeatMode.weekly);

      expect(alarms[1].weekday, DateTime.thursday);
      expect(alarms[1].scheduledDate.month, 12);
      expect(alarms[1].scheduledDate.day, 3); // Dec 3 is Thursday
      expect(alarms[1].repeatMode, MedicationAlarmRepeatMode.weekly);
    });

    test('handles endDate == today accurately without skipping today doses', () {
      final todayEnd = DateTime(2026, 11, 29);
      final med = makeMedicine(
        scheduleTimes: const ['09:00:00', '17:00:00'],
        endDate: todayEnd,
      );

      final now = tz.TZDateTime(istanbul, 2026, 11, 29, 12, 0);
      final alarms = calculateMedicationAlarms(
        medications: [med],
        now: now,
        location: istanbul,
      );

      // 09:00 passed and tomorrow is after endDate; 17:00 today is one-shot (repeatMode.none)
      expect(alarms, hasLength(1));
      expect(alarms.first.scheduleTime, '17:00:00');
      expect(alarms.first.scheduledDate.day, 29);
      expect(alarms.first.repeatMode, MedicationAlarmRepeatMode.none);

      // Yesterday endDate produces 0 alarms
      final expiredMed = makeMedicine(
        scheduleTimes: const ['17:00:00'],
        endDate: DateTime(2026, 11, 28),
      );
      expect(
        calculateMedicationAlarms(
          medications: [expiredMed],
          now: now,
          location: istanbul,
        ),
        isEmpty,
      );
    });

    test('schedules future startDate as one-shot on startDate', () {
      final now = tz.TZDateTime(istanbul, 2026, 11, 29, 10, 0);
      final med = makeMedicine(
        scheduleTimes: const ['17:00:00'],
        startDate: DateTime(2026, 12, 9),
      );

      final alarms = calculateMedicationAlarms(
        medications: [med],
        now: now,
        location: istanbul,
      );

      expect(alarms, hasLength(1));
      expect(alarms.first.scheduledDate.month, 12);
      expect(alarms.first.scheduledDate.day, 9);
      expect(alarms.first.repeatMode, MedicationAlarmRepeatMode.none);
    });

    test('skips inactive medicines', () {
      final now = tz.TZDateTime(istanbul, 2026, 11, 29, 10, 0);
      final med = makeMedicine(isActive: false);

      expect(
        calculateMedicationAlarms(
          medications: [med],
          now: now,
          location: istanbul,
        ),
        isEmpty,
      );
    });
  });
}
