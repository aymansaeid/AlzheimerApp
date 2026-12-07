import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/map_viewer/data/models/tracked_patient_model.dart';

void main() {
  group('TrackedPatientModel.fromLatestJson', () {
    test('maps zoneStatus 0, 1, and 2 to isOutOfSafeZone', () {
      final noZone = TrackedPatientModel.fromLatestJson({
        'patientId': 'p1',
        'fullName': 'Hasta 1',
        'latestLocation': {'latitude': 41.0, 'longitude': 29.0, 'zoneStatus': 0},
      });
      expect(noZone.isOutOfSafeZone, isFalse);

      final inside = TrackedPatientModel.fromLatestJson({
        'patientId': 'p1',
        'fullName': 'Hasta 1',
        'latestLocation': {'latitude': 41.0, 'longitude': 29.0, 'zoneStatus': 1},
      });
      expect(inside.isOutOfSafeZone, isFalse);

      final outside = TrackedPatientModel.fromLatestJson({
        'patientId': 'p1',
        'fullName': 'Hasta 1',
        'latestLocation': {'latitude': 41.0, 'longitude': 29.0, 'zoneStatus': 2},
      });
      expect(outside.isOutOfSafeZone, isTrue);
    });

    test('falls back to legacy isInsideSafeZone and isOutsideZone', () {
      final insideLegacy = TrackedPatientModel.fromLatestJson({
        'patientId': 'p1',
        'fullName': 'Hasta 1',
        'latestLocation': {
          'latitude': 41.0,
          'longitude': 29.0,
          'isInsideSafeZone': false,
        },
      });
      expect(insideLegacy.isOutOfSafeZone, isTrue);

      final outsideLegacy = TrackedPatientModel.fromLatestJson({
        'patientId': 'p1',
        'fullName': 'Hasta 1',
        'latestLocation': {
          'latitude': 41.0,
          'longitude': 29.0,
          'isOutsideZone': true,
        },
      });
      expect(outsideLegacy.isOutOfSafeZone, isTrue);
    });
  });
}
