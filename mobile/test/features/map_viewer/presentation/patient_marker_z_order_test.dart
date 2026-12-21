import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/features/map_viewer/domain/entities/patient_entity.dart';
import 'package:mobile/features/map_viewer/presentation/utils/patient_marker_z_order.dart';

void main() {
  const sharedLocation = LatLng(41.0082, 28.9784);

  PatientEntity makePatient(
    String id, {
    bool isOutOfSafeZone = false,
  }) {
    return PatientEntity(
      id: id,
      name: 'Patient $id',
      currentLocation: sharedLocation,
      isOutOfSafeZone: isOutOfSafeZone,
    );
  }

  List<String> idsOf(List<PatientEntity> patients) =>
      patients.map((p) => p.id).toList();

  group('PatientMarkerZOrder.sortForRendering', () {
    test('handles empty and single-element lists without throwing', () {
      expect(
        PatientMarkerZOrder.sortForRendering(
          const [],
          selectedPatientId: 'p1',
        ),
        isEmpty,
      );

      final single = [makePatient('p1')];
      final sorted = PatientMarkerZOrder.sortForRendering(
        single,
        selectedPatientId: null,
      );
      expect(idsOf(sorted), ['p1']);
    });

    test('moves selected patient to the end (top layer) even if first', () {
      final patients = [makePatient('p1'), makePatient('p2'), makePatient('p3')];

      final sorted = PatientMarkerZOrder.sortForRendering(
        patients,
        selectedPatientId: 'p1',
      );

      expect(idsOf(sorted), ['p2', 'p3', 'p1']);
    });

    test('places selected normal patient above out-of-safe-zone patients', () {
      final patients = [
        makePatient('p1', isOutOfSafeZone: false),
        makePatient('p2', isOutOfSafeZone: true),
        makePatient('p3', isOutOfSafeZone: false),
      ];

      final sorted = PatientMarkerZOrder.sortForRendering(
        patients,
        selectedPatientId: 'p1',
      );

      expect(idsOf(sorted), ['p3', 'p2', 'p1']);
    });

    test(
      'places out-of-safe-zone patients above normal patients when no selection or unknown id',
      () {
        final patients = [
          makePatient('p1', isOutOfSafeZone: true),
          makePatient('p2', isOutOfSafeZone: false),
          makePatient('p3', isOutOfSafeZone: true),
          makePatient('p4', isOutOfSafeZone: false),
        ];

        final withNull = PatientMarkerZOrder.sortForRendering(
          patients,
          selectedPatientId: null,
        );
        final withUnknown = PatientMarkerZOrder.sortForRendering(
          patients,
          selectedPatientId: 'unknown',
        );

        expect(idsOf(withNull), ['p2', 'p4', 'p1', 'p3']);
        expect(idsOf(withUnknown), ['p2', 'p4', 'p1', 'p3']);
      },
    );

    test('preserves relative order within normal and out-of-safe-zone groups', () {
      final patients = [
        makePatient('n1', isOutOfSafeZone: false),
        makePatient('o1', isOutOfSafeZone: true),
        makePatient('n2', isOutOfSafeZone: false),
        makePatient('o2', isOutOfSafeZone: true),
        makePatient('n3', isOutOfSafeZone: false),
        makePatient('o3', isOutOfSafeZone: true),
      ];

      final sorted = PatientMarkerZOrder.sortForRendering(
        patients,
        selectedPatientId: 'o2',
      );

      expect(idsOf(sorted), ['n1', 'n2', 'n3', 'o1', 'o3', 'o2']);
    });

    test(
      'updates top marker when switching selection between overlapping patients',
      () {
        final patients = [
          makePatient('p1', isOutOfSafeZone: true),
          makePatient('p2', isOutOfSafeZone: false),
        ];

        final selectP2 = PatientMarkerZOrder.sortForRendering(
          patients,
          selectedPatientId: 'p2',
        );
        expect(idsOf(selectP2), ['p1', 'p2']);

        final selectP1 = PatientMarkerZOrder.sortForRendering(
          patients,
          selectedPatientId: 'p1',
        );
        expect(idsOf(selectP1), ['p2', 'p1']);

        final clearSelection = PatientMarkerZOrder.sortForRendering(
          patients,
          selectedPatientId: null,
        );
        expect(idsOf(clearSelection), ['p2', 'p1']);
      },
    );

    test('does not mutate the input list', () {
      final patients = [
        makePatient('p1', isOutOfSafeZone: true),
        makePatient('p2', isOutOfSafeZone: false),
        makePatient('p3', isOutOfSafeZone: false),
      ];

      final sorted = PatientMarkerZOrder.sortForRendering(
        patients,
        selectedPatientId: 'p2',
      );

      expect(idsOf(patients), ['p1', 'p2', 'p3']);
      expect(idsOf(sorted), ['p3', 'p1', 'p2']);
    });
  });
}
