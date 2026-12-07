import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/map_viewer/domain/entities/patient_entity.dart';
import 'package:mobile/features/map_viewer/presentation/widgets/patient_horizontal_list.dart';

void main() {
  const patient = PatientEntity(
    id: 'p1',
    name: 'Hasta İki',
    currentLocation: LatLng(41.0, 29.0),
    profilePhotoUrl: null,
  );

  for (final entry in {
    'lightTheme': AppTheme.lightTheme,
    'darkTheme': AppTheme.darkTheme,
  }.entries) {
    testWidgets(
      'selected photo-less patient uses onInfo initials color in ${entry.key}',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: entry.value,
            home: Scaffold(
              body: PatientHorizontalList(
                patients: const [patient],
                selectedPatientId: 'p1',
                onPatientTap: (_) {},
              ),
            ),
          ),
        );

        final initialsText = tester.widget<Text>(find.text('Hİ'));
        expect(initialsText.style?.color, entry.value.appColors.onInfo);
      },
    );
  }
}
