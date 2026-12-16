import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/medication/domain/entities/medicine_log.dart';
import 'package:mobile/features/notifications/presentation/helpers/alert_tap_navigator.dart';

void main() {
  group('AlertTapNavigator.buildCandidateDates', () {
    test('puts previous day first when dose time is after sentAt time', () {
      // 15 Aralık 23:00 dozu için 16 Aralık 00:00'da bildirim geldiğinde
      // ilk sorgulanacak tarih 15 Aralık olmalıdır.
      final sentAt = DateTime(2026, 12, 16, 0, 0);
      final candidates = AlertTapNavigator.buildCandidateDates(
        sentAt,
        'hasta 1, saat 23:00 ilaç 2 düzenlendi dozunu almadı.',
      );

      expect(candidates.length, 2);
      expect(candidates[0].year, 2026);
      expect(candidates[0].month, 12);
      expect(candidates[0].day, 15);
      expect(candidates[1].day, 16);
    });

    test('puts sentAt day first when dose time is before sentAt time', () {
      final sentAt = DateTime(2026, 12, 16, 10, 0);
      final candidates = AlertTapNavigator.buildCandidateDates(
        sentAt,
        'hasta 1, saat 09:00 Aspirin dozunu almadı.',
      );

      expect(candidates.length, 2);
      expect(candidates[0].day, 16);
      expect(candidates[1].day, 15);
    });
  });

  group('AlertTapNavigator.selectMatchingLog', () {
    test('prefers exact referenceId match on MedicineLog.id', () {
      final log1 = MedicineLog(
        id: 'log-1',
        medicineId: 'med-1',
        medicineName: 'İlaç 2',
        dosage: '1 tablet',
        status: 2,
        scheduledAt: DateTime(2026, 12, 15, 23, 0),
      );
      final log2 = MedicineLog(
        id: 'log-2',
        medicineId: 'med-1',
        medicineName: 'İlaç 2',
        dosage: '1 tablet',
        status: 0,
        scheduledAt: DateTime(2026, 12, 15, 11, 0),
      );

      final matched = AlertTapNavigator.selectMatchingLog(
        [log2, log1],
        message: 'hasta 1, saat 23:00 ilaç 2 dozunu almadı.',
        referenceId: 'log-1',
      );

      expect(matched?.id, 'log-1');
    });

    test('matches by medicineId + time when referenceId is medicineId', () {
      final morningLog = MedicineLog(
        id: 'log-morning',
        medicineId: 'med-1',
        medicineName: 'İlaç 2',
        dosage: '1 tablet',
        status: 1,
        scheduledAt: DateTime(2026, 12, 15, 9, 0),
      );
      final nightLog = MedicineLog(
        id: 'log-night',
        medicineId: 'med-1',
        medicineName: 'İlaç 2',
        dosage: '1 tablet',
        status: 2,
        scheduledAt: DateTime(2026, 12, 15, 23, 0),
      );

      final matched = AlertTapNavigator.selectMatchingLog(
        [morningLog, nightLog],
        message: 'hasta 1, saat 23:00 ilaç 2 düzenlendi dozunu almadı.',
        referenceId: 'med-1',
      );

      expect(matched?.id, 'log-night');
    });
  });
}
