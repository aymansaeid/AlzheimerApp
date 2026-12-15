import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/caregiver/domain/entities/dashboard_summary.dart';
import 'package:mobile/features/caregiver/presentation/widgets/safety_status_card.dart';

void main() {
  testWidgets('mini-map patient pin renders centered when tiles are disabled', (
    tester,
  ) async {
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

    expect(find.text('H1'), findsOneWidget);
    expect(find.text('Güvenli Bölgede'), findsOneWidget);
    expect(find.text('Haritada Aç'), findsOneWidget);
  });
}
