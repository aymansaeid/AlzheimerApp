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
        sizedBoxes.any((box) => box.width == 46.0 && box.height == 46.0),
        isTrue,
      );
    },
  );

  testWidgets(
    'ExpandablePatientMarker keeps pointer tip anchored to marker bottom-center across scales and selection',
    (tester) async {
      const markerBoxKey = ValueKey('marker-box');

      for (final patient in [patientWithoutPhoto, patientWithPhoto]) {
        for (final scale in [0.6, 1.0]) {
          for (final isSelected in [false, true]) {
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme,
                home: Scaffold(
                  body: Center(
                    child: SizedBox(
                      key: markerBoxKey,
                      width: ExpandablePatientMarker.markerWidth(patient),
                      height: ExpandablePatientMarker.markerHeight(patient),
                      child: ExpandablePatientMarker(
                        patient: patient,
                        isSelected: isSelected,
                        scale: scale,
                        onTap: () {},
                      ),
                    ),
                  ),
                ),
              ),
            );

            final boxBottomCenter = tester
                .getRect(find.byKey(markerBoxKey))
                .bottomCenter;
            final pointerBottomCenter = tester
                .getRect(
                  find.descendant(
                    of: find.byKey(markerBoxKey),
                    matching: find.byType(CustomPaint),
                  ),
                )
                .bottomCenter;

            expect(
              pointerBottomCenter.dx,
              closeTo(boxBottomCenter.dx, 0.01),
            );
            expect(
              pointerBottomCenter.dy,
              closeTo(boxBottomCenter.dy, 0.01),
            );
          }
        }
      }
    },
  );

  testWidgets(
    'ExpandablePatientMarker renders compact avatar badge without pointer when isCompactReference is true',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ExpandablePatientMarker(
              patient: patientWithPhoto,
              isSelected: false,
              scale: 0.95,
              isCompactReference: true,
              onTap: () {},
            ),
          ),
        ),
      );

      final opacity = tester.widget<Opacity>(find.byType(Opacity));
      expect(opacity.opacity, 0.85);

      final sizedBoxes = tester.widgetList<SizedBox>(
        find.descendant(
          of: find.byType(ExpandablePatientMarker),
          matching: find.byType(SizedBox),
        ),
      );
      expect(
        sizedBoxes.any((box) => box.width == 28.0 && box.height == 28.0),
        isTrue,
      );
      expect(
        find.descendant(
          of: find.byType(ExpandablePatientMarker),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );
    },
  );
}
