import 'package:material_ui/material_ui.dart';

import '../../../medication/domain/entities/medicine_log.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/followed_patient.dart';
import 'dashboard_medicine_card.dart';
import 'latest_alert_banner.dart';
import 'safety_status_card.dart';

class DashboardContentView extends StatelessWidget {
  final DashboardSummary summary;
  final List<FollowedPatient> patients;
  final bool isSwitchingPatient;
  final VoidCallback onAlertTap;
  final ValueChanged<String> onSafetyCardTap;
  final ValueChanged<String> onViewAllMedsTap;
  final void Function(String patientId, MedicineLog med) onMedicationTap;

  const DashboardContentView({
    super.key,
    required this.summary,
    required this.patients,
    required this.isSwitchingPatient,
    required this.onAlertTap,
    required this.onSafetyCardTap,
    required this.onViewAllMedsTap,
    required this.onMedicationTap,
  });

  ({String name, String? photoUrl}) _resolvePatientInfo() {
    final targetId = summary.patientId;
    String resolvedName = summary.patientName ?? '';
    String? resolvedPhotoUrl = summary.profilePhotoUrl;

    for (final p in patients) {
      if (p.patientId == targetId) {
        if (p.fullName.isNotEmpty) {
          resolvedName = p.fullName;
        }
        resolvedPhotoUrl ??= p.profilePhotoUrl;
        break;
      }
    }
    if (resolvedName.isEmpty && patients.isNotEmpty) {
      resolvedName = patients.first.fullName;
      resolvedPhotoUrl ??= patients.first.profilePhotoUrl;
    }

    return (name: resolvedName, photoUrl: resolvedPhotoUrl);
  }

  @override
  Widget build(BuildContext context) {
    final patientInfo = _resolvePatientInfo();

    return AnimatedOpacity(
      opacity: isSwitchingPatient ? 0.65 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: isSwitchingPatient,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (summary.latestAlert != null && !summary.latestAlert!.isRead) ...[
              _alertBanner(),
              const SizedBox(height: 14),
            ],
            _safetyCard(patientInfo.name, patientInfo.photoUrl),
            const SizedBox(height: 16),
            _medicineCard(),
          ],
        ),
      ),
    );
  }

  Widget _alertBanner() {
    return LatestAlertBanner(
      alert: summary.latestAlert!,
      onTap: onAlertTap,
    );
  }

  Widget _safetyCard(String resolvedName, String? resolvedPhotoUrl) {
    return SafetyStatusCard(
      patientName: resolvedName,
      profilePhotoUrl: resolvedPhotoUrl,
      showPatientHeader: patients.length <= 1,
      latitude: summary.lastLatitude,
      longitude: summary.lastLongitude,
      zoneStatus: summary.zoneStatus,
      lastSeenAt: summary.lastSeenAt,
      batteryLevel: summary.batteryLevel,
      isCharging: summary.isCharging,
      onTap: () => onSafetyCardTap(summary.patientId),
    );
  }

  Widget _medicineCard() {
    return DashboardMedicineCard(
      taken: summary.medsTakenToday,
      total: summary.totalMedsToday,
      upcomingMeds: summary.upcomingMeds,
      onViewAllTap: () => onViewAllMedsTap(summary.patientId),
      onMedicationTap: (med) => onMedicationTap(summary.patientId, med),
    );
  }
}
