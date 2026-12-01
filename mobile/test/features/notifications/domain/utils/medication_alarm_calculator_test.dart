import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/notifications/domain/utils/medication_alarm_calculator.dart';

void main() {
  test('generateMedicationAlarmId is deterministic and within 31-bit positive range', () {
    final id1 = generateMedicationAlarmId('med-123', '09:00');
    final id2 = generateMedicationAlarmId('med-123', '09:00');

    expect(id1, equals(id2));
    expect(id1, greaterThan(0));
    expect(id1, lessThanOrEqualTo(0x7fffffff));

    // Exact FNV-1a 31-bit value to guarantee stability across Dart process restarts.
    expect(id1, equals(270372902));
  });

  test('generateMedicationAlarmId differentiates medicineId, time, and weekday keys', () {
    final base = generateMedicationAlarmId('med-1', '09:00');
    final diffMed = generateMedicationAlarmId('med-2', '09:00');
    final diffTime = generateMedicationAlarmId('med-1', '21:00');
    final diffWeekday = generateMedicationAlarmId('med-1', '09:00-d3');

    expect({base, diffMed, diffTime, diffWeekday}.length, 4);
  });
}
