import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/caregiver/domain/entities/dashboard_summary.dart';
import 'package:mobile/features/caregiver/presentation/widgets/safety_status_card.dart';

void main() {
  testWidgets('mini-map patient marker uses center alignment', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SafetyStatusCard(
            patientName: 'Hasta 1',
            latitude: 41.0,
            longitude: 29.0,
            zoneStatus: PatientZoneStatus.insideSafeZone,
            enableMapTiles: false,
          ),
        ),
      ),
    );

    final markerLayer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    expect(markerLayer.markers, hasLength(1));
    expect(markerLayer.markers.first.alignment, Alignment.center);
    expect(markerLayer.markers.first.height, 50);
  });
}
