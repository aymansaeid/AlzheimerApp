import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/caregiver/data/models/dashboard_summary_model.dart';
import 'package:mobile/features/caregiver/domain/entities/dashboard_summary.dart';

void main() {
  group('DashboardSummaryModel.fromJson', () {
    test('parses full updated dashboard endpoint response and ignores permissions', () {
      final json = <String, dynamic>{
        'patientId': '3fa85f64-5717-4562-b3fc-2c963f66afa6',
        'patientName': 'Ayşe Yılmaz',
        'profilePhotoUrl': 'https://example.com/photo.jpg',
        'lastLatitude': 41.0082,
        'lastLongitude': 28.9784,
        'zoneStatus': 2,
        'lastSeenAt': '2026-12-07T11:21:00.513Z',
        'batteryLevel': 42,
        'isCharging': true,
        'unreadAlertCount': 3,
        'latestAlert': {
          'id': 'alert-1',
          'patientId': '3fa85f64-5717-4562-b3fc-2c963f66afa6',
          'alertType': 5,
          'message': '1 saattir konum alınamıyor.',
          'isRead': false,
          'sentAt': '2026-12-07T11:20:00.000Z',
        },
        'medsTakenToday': 2,
        'totalMedsToday': 5,
        'upcomingMeds': [
          {
            'id': 'log-1',
            'medicineId': 'med-1',
            'medicineName': 'Aspirin',
            'dosage': '1 tablet',
            'instructions': 'Tok karnına',
            'status': 0,
            'scheduledAt': '2026-12-07T14:00:00.000Z',
            'takenAt': null,
            'note': null,
          },
        ],
        'currentUserIsAdmin': true,
        'permissions': {
          'canView': true,
          'isPrimaryAdmin': true,
          'canMarkDoses': true,
          'canManageMedicines': true,
          'canManageSafeZones': true,
          'canAddMemories': true,
          'canManageAllMemories': true,
          'canManageCareTeam': true,
        },
      };

      final model = DashboardSummaryModel.fromJson(json);

      expect(model.patientId, '3fa85f64-5717-4562-b3fc-2c963f66afa6');
      expect(model.patientName, 'Ayşe Yılmaz');
      expect(model.profilePhotoUrl, 'https://example.com/photo.jpg');
      expect(model.lastLatitude, 41.0082);
      expect(model.lastLongitude, 28.9784);
      expect(model.zoneStatus, PatientZoneStatus.outsideSafeZone);
      expect(model.isOutsideSafeZone, isTrue);
      expect(model.isPatientSafe, isFalse);
      expect(model.hasLocationData, isTrue);
      expect(model.lastSeenAt, isNotNull);
      expect(model.batteryLevel, 42);
      expect(model.isCharging, isTrue);
      expect(model.unreadAlertCount, 3);
      expect(model.latestAlert, isNotNull);
      expect(model.latestAlert!.alertType, 5);
      expect(model.latestAlert!.isLocationLostAlert, isTrue);
      expect(model.latestAlert!.isRead, isFalse);
      expect(model.medsTakenToday, 2);
      expect(model.totalMedsToday, 5);
      expect(model.upcomingMeds.length, 1);
      expect(model.upcomingMeds.first.medicineName, 'Aspirin');
      expect(model.currentUserIsAdmin, isTrue);
    });

    test('parses zoneStatus 0 (noSafeZone) and 1 (insideSafeZone)', () {
      final noZone = DashboardSummaryModel.fromJson({
        'patientId': 'p1',
        'zoneStatus': 0,
        'medsTakenToday': 0,
        'totalMedsToday': 0,
        'unreadAlertCount': 0,
      });
      expect(noZone.zoneStatus, PatientZoneStatus.noSafeZone);
      expect(noZone.isOutsideSafeZone, isFalse);
      expect(noZone.isPatientSafe, isTrue);

      final inside = DashboardSummaryModel.fromJson({
        'patientId': 'p1',
        'zoneStatus': 1,
        'medsTakenToday': 0,
        'totalMedsToday': 0,
        'unreadAlertCount': 0,
      });
      expect(inside.zoneStatus, PatientZoneStatus.insideSafeZone);
      expect(inside.isOutsideSafeZone, isFalse);
      expect(inside.isPatientSafe, isTrue);
    });

    test('falls back to legacy isCurrentlyOutside when zoneStatus is absent', () {
      final outsideLegacy = DashboardSummaryModel.fromJson({
        'patientId': 'p1',
        'isCurrentlyOutside': true,
        'medsTakenToday': 0,
        'totalMedsToday': 0,
        'unreadAlertCount': 0,
      });
      expect(outsideLegacy.zoneStatus, PatientZoneStatus.outsideSafeZone);

      final insideLegacy = DashboardSummaryModel.fromJson({
        'patientId': 'p1',
        'isCurrentlyOutside': false,
        'medsTakenToday': 0,
        'totalMedsToday': 0,
        'unreadAlertCount': 0,
      });
      expect(insideLegacy.zoneStatus, PatientZoneStatus.insideSafeZone);
    });

    test('handles null/empty profilePhotoUrl, latestAlert, and upcomingMeds', () {
      final model = DashboardSummaryModel.fromJson({
        'patientId': 'p1',
        'profilePhotoUrl': '   ',
        'latestAlert': null,
        'upcomingMeds': null,
        'medsTakenToday': 0,
        'totalMedsToday': 0,
        'unreadAlertCount': 0,
      });

      expect(model.profilePhotoUrl, isNull);
      expect(model.latestAlert, isNull);
      expect(model.upcomingMeds, isEmpty);
      expect(model.hasLocationData, isFalse);
    });
  });
}
