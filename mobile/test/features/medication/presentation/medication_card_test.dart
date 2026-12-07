import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/medication/domain/entities/medicine_log.dart';
import 'package:mobile/features/medication/presentation/widgets/medication_card.dart';

void main() {
  final now = DateTime(2026, 12, 7, 15, 0);

  MedicineLog makeLog({
    required int status,
    required DateTime scheduledAt,
  }) {
    return MedicineLog(
      id: 'log-1',
      medicineId: 'med-1',
      medicineName: 'Aspirin',
      dosage: '1 Hap',
      status: status,
      scheduledAt: scheduledAt,
    );
  }

  testWidgets('future pending dose shows Saati gelmedi without button or checkmark', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MedicationCard(
            medication: makeLog(
              status: 0,
              scheduledAt: now.add(const Duration(hours: 2)),
            ),
            isPatient: true,
            currentDateTime: now,
            onTap: () {},
            onMarkAsTaken: () {},
          ),
        ),
      ),
    );

    expect(find.text('Saati gelmedi'), findsOneWidget);
    expect(find.text('Aldım'), findsNothing);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
  });

  testWidgets('delayed (status 3) past dose keeps Aldım active for patient', (
    tester,
  ) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MedicationCard(
            medication: makeLog(
              status: 3,
              scheduledAt: now.subtract(const Duration(hours: 1)),
            ),
            isPatient: true,
            currentDateTime: now,
            onTap: () {},
            onMarkAsTaken: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Aldım'), findsOneWidget);
    await tester.tap(find.text('Aldım'));
    await tester.pump();
    expect(tapped, isTrue);
  });

  testWidgets('missed (status 2) past dose keeps Aldım active for patient', (
    tester,
  ) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MedicationCard(
            medication: makeLog(
              status: 2,
              scheduledAt: now.subtract(const Duration(hours: 3)),
            ),
            isPatient: true,
            currentDateTime: now,
            onTap: () {},
            onMarkAsTaken: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Aldım'), findsOneWidget);
    await tester.tap(find.text('Aldım'));
    await tester.pump();
    expect(tapped, isTrue);
  });

  for (final isPatient in [true, false]) {
    testWidgets(
      'taken-late dose displays Geç alındı warning badge instead of Alındı (isPatient=$isPatient)',
      (tester) async {
        final scheduled = now.subtract(const Duration(hours: 1));
        final taken = scheduled.add(const Duration(minutes: 25));

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: MedicationCard(
                medication: MedicineLog(
                  id: 'log-late',
                  medicineId: 'med-1',
                  medicineName: 'Aspirin',
                  dosage: '1 Hap',
                  status: 1,
                  scheduledAt: scheduled,
                  takenAt: taken,
                ),
                isPatient: isPatient,
                currentDateTime: now,
                onTap: () {},
              ),
            ),
          ),
        );

        expect(find.text('Geç alındı • 25 dk'), findsOneWidget);
        expect(find.text('Alındı'), findsNothing);
        final card = tester.widget<Card>(find.byType(Card));
        expect(card.color, AppTheme.lightTheme.appColors.warningContainer);
      },
    );
  }
}
