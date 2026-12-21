import '../../domain/entities/patient_entity.dart';

/// Orders patients for map painting/hit-testing so higher-priority markers
/// (and safe zone overlays) are rendered last and therefore appear on top.
///
/// Paint order (bottom -> top):
/// 1. Normal, non-selected patients (preserving original relative order)
/// 2. Out-of-safe-zone, non-selected patients (preserving original relative order)
/// 3. Selected patient (always on top, regardless of safe zone status)
abstract final class PatientMarkerZOrder {
  static List<PatientEntity> sortForRendering(
    List<PatientEntity> patients, {
    required String? selectedPatientId,
  }) {
    if (patients.length <= 1) return List<PatientEntity>.of(patients);

    final normal = <PatientEntity>[];
    final outOfSafeZone = <PatientEntity>[];
    final selected = <PatientEntity>[];

    for (final patient in patients) {
      if (selectedPatientId != null && patient.id == selectedPatientId) {
        selected.add(patient);
      } else if (patient.isOutOfSafeZone) {
        outOfSafeZone.add(patient);
      } else {
        normal.add(patient);
      }
    }

    return [...normal, ...outOfSafeZone, ...selected];
  }
}
