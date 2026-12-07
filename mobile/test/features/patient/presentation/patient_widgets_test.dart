import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/utils/phone_launcher.dart';
import 'package:mobile/core/widgets/section_title.dart';
import 'package:mobile/features/patient/domain/entities/loved_one.dart';
import 'package:mobile/features/patient/presentation/widgets/loved_ones_grid.dart';
import 'package:mobile/features/patient/presentation/widgets/patient_medication_card.dart';

void main() {
  testWidgets('PatientMedicationCard displays dosage/instructions and handles Aldım tap', (
    tester,
  ) async {
    bool marked = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: PatientMedicationCard(
            name: 'Aspirin',
            time: '09:00',
            dosage: '1 tablet',
            instructions: 'Tok karnına',
            isTaken: false,
            isFuture: false,
            onMarkAsTaken: () => marked = true,
          ),
        ),
      ),
    );

    expect(find.text('Aspirin'), findsOneWidget);
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('1 tablet • Tok karnına'), findsOneWidget);
    expect(find.text('Aldım'), findsOneWidget);

    await tester.tap(find.text('Aldım'));
    await tester.pump();
    expect(marked, isTrue);
  });

  testWidgets('PatientMedicationCard shows Saati gelmedi without button or checkmark for future dose', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: PatientMedicationCard(
            name: 'Vitamin D',
            time: '20:00',
            dosage: '1 kapsül',
            isTaken: false,
            isFuture: true,
            onMarkAsTaken: () {},
          ),
        ),
      ),
    );

    expect(find.text('Saati gelmedi'), findsOneWidget);
    expect(find.text('Aldım'), findsNothing);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    expect(find.byIcon(Icons.schedule_rounded), findsOneWidget);
  });

  testWidgets('SectionTitle with trailing renders inside SingleChildScrollView without RenderFlex overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(
                  text: 'Bugünkü İlaçlar',
                  trailing: TextButton(
                    onPressed: () {},
                    child: const Text('Tümü'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Bugünkü İlaçlar'.toUpperCase()), findsOneWidget);
    expect(find.text('Tümü'), findsOneWidget);
  });

  testWidgets('LovedOnesGrid shows 2-line info and opens confirmation dialog on call tap', (
    tester,
  ) async {
    const lovedOne = LovedOne(
      followerId: 'f1',
      fullName: 'Ahmet Yılmaz',
      relationshipType: 'Oğlu',
      phone: '05551234567',
      isPrimary: true,
      joinedAt: '2026-12-01T10:00:00Z',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: LayoutBuilder(
            builder: (context, constraints) => LovedOnesGrid(
              lovedOnes: const [lovedOne],
              constraints: constraints,
              onMemoryPersonTapped: (_) {},
              onCallLovedOne: (person) => PhoneLauncher.confirmAndCallPhone(
                context,
                personName: person.fullName,
                relationship: person.relationshipType,
                rawPhone: person.phone,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Ahmet Yılmaz'), findsOneWidget);
    expect(find.text('Oğlu'), findsOneWidget);
    expect(find.byIcon(Icons.phone_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.phone_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Ahmet Yılmaz (Oğlu)'), findsOneWidget);
    expect(find.text('Ahmet Yılmaz aransın mı?'), findsOneWidget);
    expect(find.text('İptal'), findsOneWidget);
    expect(find.text('Ara'), findsOneWidget);

    await tester.tap(find.text('İptal'));
    await tester.pumpAndSettle();
    expect(find.text('Ahmet Yılmaz aransın mı?'), findsNothing);
  });
}
