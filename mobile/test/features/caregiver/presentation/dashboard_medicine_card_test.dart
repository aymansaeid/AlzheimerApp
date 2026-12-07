import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/caregiver/presentation/widgets/dashboard_medicine_card.dart';
import 'package:mobile/features/medication/domain/entities/medicine_log.dart';

void main() {
  final baseDay = DateTime(2026, 12, 7);

  final doseMorning = MedicineLog(
    id: 'l1',
    medicineId: 'm1',
    medicineName: 'Sabah İlacı',
    dosage: '1 tablet',
    status: 0,
    scheduledAt: baseDay.add(const Duration(hours: 9)),
  );
  final doseNoon = MedicineLog(
    id: 'l2',
    medicineId: 'm2',
    medicineName: 'Öğle İlacı',
    dosage: '2 tablet',
    instructions: 'Tok karnına',
    status: 2,
    scheduledAt: baseDay.add(const Duration(hours: 13)),
  );
  final doseEvening = MedicineLog(
    id: 'l3',
    medicineId: 'm3',
    medicineName: 'Akşam İlacı',
    dosage: '1 tablet',
    status: 0,
    scheduledAt: baseDay.add(const Duration(hours: 20)),
  );

  testWidgets('renders empty state when total is 0', (tester) async {
    bool viewAllTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: DashboardMedicineCard(
            taken: 0,
            total: 0,
            upcomingMeds: const [],
            onViewAllTap: () => viewAllTapped = true,
            onMedicationTap: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Bugünkü İlaçlar'), findsOneWidget);
    expect(find.text('Bugün için planlanmış ilaç yok'), findsOneWidget);

    await tester.tap(find.text('Tümünü Gör'));
    await tester.pump();
    expect(viewAllTapped, isTrue);
  });

  testWidgets('renders compliance progress and at most 2 sorted upcoming doses', (
    tester,
  ) async {
    MedicineLog? tappedDose;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: DashboardMedicineCard(
            taken: 2,
            total: 5,
            upcomingMeds: [doseEvening, doseMorning, doseNoon],
            onViewAllTap: () {},
            onMedicationTap: (med) => tappedDose = med,
          ),
        ),
      ),
    );

    expect(find.text('2 / 5'), findsOneWidget);
    expect(find.text('%40'), findsOneWidget);
    expect(find.text('Sabah İlacı'), findsOneWidget);
    expect(find.text('Öğle İlacı'), findsOneWidget);
    expect(find.text('Akşam İlacı'), findsNothing);

    await tester.tap(find.text('Sabah İlacı'));
    await tester.pump();
    expect(tappedDose?.id, 'l1');
  });

  testWidgets('renders completion message when all meds taken and no upcoming', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: DashboardMedicineCard(
            taken: 3,
            total: 3,
            upcomingMeds: const [],
            onViewAllTap: () {},
            onMedicationTap: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text('%100'), findsOneWidget);
    expect(find.text('Bugünkü tüm ilaçlar alındı.'), findsOneWidget);
  });

  testWidgets('places taken/total pill in progress row so Bugünkü İlaçlar keeps full header space', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: DashboardMedicineCard(
                taken: 2,
                total: 5,
                upcomingMeds: [doseMorning],
                onViewAllTap: () {},
                onMedicationTap: (_) {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final headerRow = find.ancestor(
      of: find.text('Bugünkü İlaçlar'),
      matching: find.byType(Row),
    );
    final progressRow = find.ancestor(
      of: find.byType(LinearProgressIndicator),
      matching: find.byType(Row),
    );

    expect(
      find.descendant(of: headerRow, matching: find.text('2 / 5')),
      findsNothing,
    );
    expect(
      find.descendant(of: progressRow, matching: find.text('2 / 5')),
      findsOneWidget,
    );
  });
}
