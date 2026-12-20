import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/notifications/domain/entities/notification_payload.dart';

void main() {
  group('NotificationPayload.fromMap', () {
    test('parses SAFEZONE_EXIT breach (non-reminder)', () {
      final payload = NotificationPayload.fromMap({
        'type': 'SAFEZONE_EXIT',
        'alertType': 'SafeZoneBreach',
        'patientId': 'p1',
        'patientName': 'Hasta 1',
        'zoneName': 'Ev',
        'isReminder': 'false',
        'latitude': '41.0082',
        'longitude': '28.9784',
      });

      expect(payload.actionType, NotificationActionType.safeZoneExit);
      expect(payload.isCaregiverAction, isTrue);
      expect(payload.isPatientAction, isFalse);
      expect(payload.isAlertCenterEvent, isTrue);
      expect(payload.isLocationStatusEvent, isTrue);
      expect(payload.isReminder, isFalse);
      expect(payload.zoneName, 'Ev');
      expect(payload.latitude, 41.0082);
      expect(payload.longitude, 28.9784);
      expect(
        payload.resolveRouteForRole('caregiver'),
        '/caregiver/map?patientId=p1',
      );
    });

    test('parses SAFEZONE_EXIT reminder (not an alert center event)', () {
      final payload = NotificationPayload.fromMap({
        'type': 'SAFEZONE_EXIT',
        'patientId': 'p1',
        'patientName': 'Hasta 1',
        'isReminder': 'true',
        'minutesOutside': '30',
      });

      expect(payload.actionType, NotificationActionType.safeZoneExit);
      expect(payload.isReminder, isTrue);
      expect(payload.minutesOutside, 30);
      expect(payload.isAlertCenterEvent, isFalse);
      expect(payload.isLocationStatusEvent, isTrue);
      expect(payload.dedupKey, contains('reminder:30'));
    });

    test('parses SAFEZONE_RETURN', () {
      final payload = NotificationPayload.fromMap({
        'type': 'SAFEZONE_RETURN',
        'patientId': 'p1',
        'patientName': 'Hasta 1',
        'zoneName': 'Ev',
        'latitude': '41.0082',
        'longitude': '28.9784',
      });

      expect(payload.actionType, NotificationActionType.safeZoneReturn);
      expect(payload.isCaregiverAction, isTrue);
      expect(payload.isAlertCenterEvent, isFalse);
      expect(payload.isLocationStatusEvent, isTrue);
      expect(
        payload.resolveRouteForRole('caregiver'),
        '/caregiver/map?patientId=p1',
      );
    });

    test('parses LOCATION_LOST', () {
      final payload = NotificationPayload.fromMap({
        'type': 'LOCATION_LOST',
        'alertType': 'LocationLost',
        'patientId': 'p1',
        'patientName': 'Hasta 1',
        'lastSeenAt': '2026-12-07T09:37:00.0000000Z',
        'minutesSilent': '61',
        'latitude': '41.0082',
        'longitude': '28.9784',
        'batteryLevel': '8',
      });

      expect(payload.actionType, NotificationActionType.locationLost);
      expect(payload.isCaregiverAction, isTrue);
      expect(payload.isAlertCenterEvent, isTrue);
      expect(payload.isLocationStatusEvent, isTrue);
      expect(payload.minutesSilent, 61);
      expect(payload.batteryLevel, 8);
      expect(payload.lastSeenAt, isNotNull);
      expect(
        payload.resolveRouteForRole('caregiver'),
        '/caregiver/map?patientId=p1',
      );
    });

    test('parses LOCATION_RESTORED', () {
      final payload = NotificationPayload.fromMap({
        'type': 'LOCATION_RESTORED',
        'patientId': 'p1',
        'patientName': 'Hasta 1',
        'latitude': '41.0082',
        'longitude': '28.9784',
      });

      expect(payload.actionType, NotificationActionType.locationRestored);
      expect(payload.isCaregiverAction, isTrue);
      expect(payload.isAlertCenterEvent, isFalse);
      expect(payload.isLocationStatusEvent, isTrue);
      expect(
        payload.resolveRouteForRole('caregiver'),
        '/caregiver/map?patientId=p1',
      );
    });

    test('parses MEDICATION_MISSED, EMERGENCY_SOS, MEDICATION_REMINDER', () {
      final missed = NotificationPayload.fromMap({
        'type': 'MEDICATION_MISSED',
        'patientId': 'p1',
        'medicineLogId': 'log1',
        'medicineName': 'Aspirin',
        'scheduledTime': '09:00',
      });
      expect(missed.actionType, NotificationActionType.medicationMissed);
      expect(missed.isAlertCenterEvent, isTrue);
      expect(
        missed.resolveRouteForRole(
          'caregiver',
          now: DateTime(2026, 12, 16, 10, 0),
        ),
        '/caregiver/notifications/medication-detail/log1'
        '?patientId=p1&date=2026-12-16&fallbackPrevDay=true',
      );

      final missedMidnight = NotificationPayload.fromMap({
        'type': 'MEDICATION_MISSED',
        'patientId': 'p1',
        'medicineLogId': 'log2',
        'medicineName': 'İlaç 2',
        'scheduledTime': '23:00',
      });
      expect(
        missedMidnight.resolveRouteForRole(
          'caregiver',
          now: DateTime(2026, 12, 16, 0, 5),
        ),
        '/caregiver/notifications/medication-detail/log2'
        '?patientId=p1&date=2026-12-15&fallbackPrevDay=true',
      );

      final missedWithoutLogId = NotificationPayload.fromMap({
        'type': 'MEDICATION_MISSED',
        'patientId': 'p1',
        'medicineName': 'Aspirin',
      });
      expect(
        missedWithoutLogId.resolveRouteForRole('caregiver'),
        '/caregiver/medications?patientId=p1',
      );

      final sos = NotificationPayload.fromMap({
        'type': 'EMERGENCY_SOS',
        'alertId': 'a1',
        'patientId': 'p1',
        'message': 'Hasta 1 acil yardım istiyor!',
      });
      expect(sos.actionType, NotificationActionType.emergencySos);
      expect(sos.isAlertCenterEvent, isTrue);
      expect(
        sos.resolveRouteForRole('caregiver'),
        '/caregiver/map?patientId=p1',
      );

      final reminder = NotificationPayload.fromMap({
        'type': 'MEDICATION_REMINDER',
        'patientId': 'p1',
        'medicineLogId': 'log1',
        'medicineName': 'Aspirin',
        'scheduledTime': '09:00',
      });
      expect(reminder.actionType, NotificationActionType.medicationReminder);
      expect(reminder.isPatientAction, isTrue);
      expect(reminder.isCaregiverAction, isFalse);
      expect(reminder.resolveRouteForRole('patient'), '/patient/medications');
    });

    test('parses ROLE_UPDATED, CARE_TEAM_JOINED, CARE_TEAM_REMOVED', () {
      final role = NotificationPayload.fromMap({
        'type': 'ROLE_UPDATED',
        'patientId': 'p1',
        'patientName': 'Hasta 1',
        'isPrimaryAdmin': 'true',
      });
      expect(role.actionType, NotificationActionType.roleUpdated);
      expect(role.isCareTeamEvent, isTrue);
      expect(role.resolveRouteForRole('caregiver'), '/caregiver/network');

      final joined = NotificationPayload.fromMap({
        'type': 'CARE_TEAM_JOINED',
        'patientId': 'p1',
        'memberName': 'Ahmet Yılmaz',
      });
      expect(joined.actionType, NotificationActionType.careTeamJoined);
      expect(joined.isCareTeamEvent, isTrue);
      expect(joined.resolveRouteForRole('caregiver'), '/caregiver/network');

      final removed = NotificationPayload.fromMap({
        'type': 'CARE_TEAM_REMOVED',
        'patientId': 'p1',
      });
      expect(removed.actionType, NotificationActionType.careTeamRemoved);
      expect(removed.isCareTeamEvent, isTrue);
      expect(removed.resolveRouteForRole('caregiver'), '/caregiver/dashboard');
    });

    test('parses NETWORK_UPDATED as silent care-team event for both roles', () {
      final updated = NotificationPayload.fromMap({
        'type': 'NETWORK_UPDATED',
        'patientId': 'p1',
        'change': 'RELATIONSHIP_UPDATED',
      });

      expect(updated.actionType, NotificationActionType.networkUpdated);
      expect(updated.patientId, 'p1');
      expect(updated.change, 'RELATIONSHIP_UPDATED');
      expect(updated.isCareTeamEvent, isTrue);
      expect(updated.isCaregiverAction, isFalse);
      expect(updated.isPatientAction, isFalse);
      expect(updated.isAlertCenterEvent, isFalse);
      expect(updated.resolveRouteForRole('caregiver'), isNull);
      expect(updated.resolveRouteForRole('patient'), isNull);
    });
  });
}
