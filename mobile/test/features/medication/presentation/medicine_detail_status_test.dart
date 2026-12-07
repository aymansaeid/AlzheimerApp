import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/medication/domain/entities/medicine_log.dart';
import 'package:mobile/features/medication/presentation/widgets/medicine_status_info_card.dart';

void main() {
  final baseTime = DateTime(2026, 12, 7, 10, 0);

  testWidgets('MedicineStatusInfoCard uses orange warning styling for delayed (status 3)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MedicineStatusInfoCard(
            medication: MedicineLog(
              id: 'l1',
              medicineId: 'm1',
              medicineName: 'Aspirin',
              dosage: '1 Hap',
              status: 3,
              scheduledAt: baseTime,
            ),
            isFuture: false,
            isPatient: true,
          ),
        ),
      ),
    );

    expect(find.text('İlaç Saati Geçti'), findsOneWidget);
    final container = tester.widget<Container>(find.byType(Container).first);
    final decoration = container.decoration as BoxDecoration;
    expect(decoration.color, AppTheme.lightTheme.appColors.warningContainer);
  });

  testWidgets('MedicineStatusInfoCard shows orange warning for taken-late in patient view too', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MedicineStatusInfoCard(
            medication: MedicineLog(
              id: 'l2',
              medicineId: 'm1',
              medicineName: 'Aspirin',
              dosage: '1 Hap',
              status: 1,
              scheduledAt: baseTime,
              takenAt: baseTime.add(const Duration(minutes: 15)),
            ),
            isFuture: false,
            isPatient: true,
          ),
        ),
      ),
    );

    expect(find.text('Geç Alınan İlaç'), findsOneWidget);
    expect(
      find.text('İlaç planlanan saatten 15 dk geç alındı.'),
      findsOneWidget,
    );
    final container = tester.widget<Container>(find.byType(Container).first);
    final decoration = container.decoration as BoxDecoration;
    expect(decoration.color, AppTheme.lightTheme.appColors.warningContainer);
  });
}
