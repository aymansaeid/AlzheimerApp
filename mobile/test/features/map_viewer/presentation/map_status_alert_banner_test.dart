import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/map_viewer/domain/entities/patient_entity.dart';
import 'package:mobile/features/map_viewer/domain/entities/safe_zone_entity.dart';
import 'package:mobile/features/map_viewer/presentation/widgets/map_status_alert_banner.dart';

void main() {
  final now = DateTime(2026, 12, 7, 15, 0);

  final hasta1 = PatientEntity(
    id: 'p1',
    name: 'hasta 1',
    currentLocation: const LatLng(41.1025872, 29.0519599),
    lastUpdatedAt: now.subtract(const Duration(hours: 3, minutes: 20)),
    isOutOfSafeZone: true,
    safeZones: const [
      SafeZoneEntity(
        id: 'z1',
        name: 'Ev',
        center: LatLng(52.52, 13.405),
        radiusInMeters: 493,
      ),
    ],
  );

  final hasta2 = PatientEntity(
    id: 'p2',
    name: 'hasta 2',
    currentLocation: const LatLng(37.4969214, -122.3129258),
    lastUpdatedAt: now.subtract(const Duration(days: 3, hours: 1)),
    isOutOfSafeZone: false,
    safeZones: const [],
  );

  final freshPatient = PatientEntity(
    id: 'p3',
    name: 'hasta 3',
    currentLocation: const LatLng(41.0, 29.0),
    lastUpdatedAt: now.subtract(const Duration(minutes: 10)),
    isOutOfSafeZone: false,
    safeZones: const [
      SafeZoneEntity(
        id: 'z2',
        name: 'Ev',
        center: LatLng(41.0, 29.0),
        radiusInMeters: 200,
      ),
    ],
  );

  group('MapStatusAlertBanner.resolveAlerts', () {
    test('returns empty list when a patient is selected', () {
      final alerts = MapStatusAlertBanner.resolveAlerts(
        patients: [hasta1, hasta2],
        selectedPatient: hasta1,
        now: now,
      );

      expect(alerts, isEmpty);
    });

    test('returns only highest-priority out-of-zone alert when no patient selected', () {
      final alerts = MapStatusAlertBanner.resolveAlerts(
        patients: [hasta1, hasta2],
        selectedPatient: null,
        now: now,
      );

      expect(alerts.length, 1);
      expect(alerts[0].severity, MapStatusAlertSeverity.danger);
      expect(alerts[0].message, 'hasta 1 güvenli bölge dışında!');
      expect(alerts[0].targetPatient?.id, 'p1');
    });

    test('returns stale-location alert when no patient is out of safe zone', () {
      final alerts = MapStatusAlertBanner.resolveAlerts(
        patients: [hasta2],
        selectedPatient: null,
        now: now,
      );

      expect(alerts.length, 1);
      expect(alerts[0].severity, MapStatusAlertSeverity.warning);
      expect(alerts[0].message, 'hasta 2 • 3 gündür konum alınamıyor');
      expect(alerts[0].targetPatient?.id, 'p2');
    });

    test('returns missing-safe-zone alert when location is fresh but no safe zone', () {
      final missingZoneFresh = freshPatient.copyWith(safeZones: const []);
      final alerts = MapStatusAlertBanner.resolveAlerts(
        patients: [missingZoneFresh],
        selectedPatient: null,
        now: now,
      );

      expect(alerts.length, 1);
      expect(alerts[0].severity, MapStatusAlertSeverity.warning);
      expect(
        alerts[0].message,
        'hasta 3 için güvenli bölge tanımlanmamış',
      );
    });

    test('returns empty list for fresh inside-zone patient with safe zone', () {
      final alerts = MapStatusAlertBanner.resolveAlerts(
        patients: [freshPatient],
        selectedPatient: null,
        now: now,
      );

      expect(alerts, isEmpty);
    });
  });

  testWidgets('MapStatusAlertBanner renders single priority alert and triggers onAlertTap', (
    tester,
  ) async {
    PatientEntity? tappedPatient;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MapStatusAlertBanner(
            patients: [hasta1, hasta2],
            selectedPatient: null,
            now: now,
            onAlertTap: (patient) => tappedPatient = patient,
          ),
        ),
      ),
    );

    expect(find.text('hasta 1 güvenli bölge dışında!'), findsOneWidget);

    await tester.tap(find.text('hasta 1 güvenli bölge dışında!'));
    await tester.pump();

    expect(tappedPatient?.id, 'p1');
  });
}
