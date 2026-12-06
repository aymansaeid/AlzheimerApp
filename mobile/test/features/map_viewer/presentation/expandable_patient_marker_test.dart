import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/map_viewer/domain/entities/patient_entity.dart';
import 'package:mobile/features/map_viewer/presentation/widgets/expandable_patient_marker.dart';

void main() {
  const patientWithoutPhoto = PatientEntity(
    id: 'p1',
    name: 'Ahmet Yılmaz',
    profilePhotoUrl: null,
  );
  const patientWithPhoto = PatientEntity(
    id: 'p2',
    name: 'Ayşe Demir',
    profilePhotoUrl: 'https://example.com/avatar.jpg',
  );

  test('marker dimensions are smaller without photo and larger with photo', () {
    expect(ExpandablePatientMarker.hasProfilePhoto(patientWithoutPhoto), isFalse);
    expect(ExpandablePatientMarker.hasProfilePhoto(patientWithPhoto), isTrue);

    expect(
      ExpandablePatientMarker.markerWidth(patientWithoutPhoto),
      lessThan(ExpandablePatientMarker.markerWidth(patientWithPhoto)),
    );
    expect(
      ExpandablePatientMarker.markerHeight(patientWithoutPhoto),
      lessThan(ExpandablePatientMarker.markerHeight(patientWithPhoto)),
    );
  });

  testWidgets(
    'ExpandablePatientMarker renders smaller avatar without photo and larger with photo',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Row(
              children: [
                ExpandablePatientMarker(
                  patient: patientWithoutPhoto,
                  isSelected: false,
                  onTap: () {},
                ),
                ExpandablePatientMarker(
                  patient: patientWithPhoto,
                  isSelected: false,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      );

      final smallAvatar = tester.widget<CircleAvatar>(
        find.byType(CircleAvatar).first,
      );
      expect(smallAvatar.radius, 18.0);

      final sizedBoxes = tester.widgetList<SizedBox>(
        find.descendant(
          of: find.byType(ExpandablePatientMarker).last,
          matching: find.byType(SizedBox),
        ),
      );
      expect(
        sizedBoxes.any((box) => box.width == 64.0 && box.height == 64.0),
        isTrue,
      );
    },
  );
}
