import '../../domain/entities/patient_entity.dart';

/// Harita üzerindeki hasta işaretçilerini (marker) ve güvenli bölge çizimlerini
/// önem önceliğine göre alt-üst (z-order) sırasında dizer.
///
/// Çizim ve tıklama önceliği (alttan üste):
/// 1. Güvenli bölgede olan, seçili olmayan hastalar (orijinal sıra korunur).
/// 2. Güvenli bölge dışındaki, seçili olmayan hastalar (orijinal sıra korunur).
/// 3. Seçili hasta (durumdan bağımsız olarak her zaman en üstte).
abstract final class PatientMarkerZOrder {
  /// Verilen [patients] listesini [selectedPatientId] üstte kalacak şekilde
  /// çizim sırasına göre yeni bir liste halinde döndürür.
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
