import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/utils/phone_launcher.dart';
import 'package:mobile/core/widgets/app_bottom_nav_bar.dart';
import 'package:mobile/core/widgets/section_title.dart';
import 'package:mobile/features/patient/domain/entities/loved_one.dart';
import 'package:mobile/features/patient/domain/entities/patient_dashboard.dart';
import 'package:mobile/features/patient/presentation/bloc/patient_dashboard_bloc.dart';
import 'package:mobile/features/patient/presentation/widgets/loved_ones_grid.dart';
import 'package:mobile/features/patient/presentation/widgets/patient_dashboard_loaded_view.dart';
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

  testWidgets('PatientDashboardLoadedView scrolls to top when isSendingSos becomes true', (
    tester,
  ) async {
    final lovedOnes = List.generate(
      6,
      (i) => LovedOne(
        followerId: 'f$i',
        fullName: 'Yakın $i',
        relationshipType: 'Aile',
        phone: '0555123456$i',
        isPrimary: i == 0,
        joinedAt: '2026-12-01T10:00:00Z',
      ),
    );
    final dashboard = PatientDashboard(
      patientName: 'Ayşe Demir',
      todayMedicines: const [],
      lovedOnes: lovedOnes,
    );

    Widget buildView(bool isSendingSos) {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        home: PatientDashboardLoadedView(
          state: PatientDashboardLoaded(
            dashboard,
            isSendingSos: isSendingSos,
          ),
        ),
      );
    }

    await tester.pumpWidget(buildView(false));
    await tester.pumpAndSettle();

    final scrollFinder = find.byType(SingleChildScrollView);
    await tester.drag(scrollFinder, const Offset(0, -300));
    await tester.pumpAndSettle();

    final controller =
        tester.widget<SingleChildScrollView>(scrollFinder).controller!;
    expect(controller.offset, greaterThan(0));

    await tester.pumpWidget(buildView(true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(controller.offset, 0);
  });

  testWidgets('AppBottomNavBar blocks tab taps when isEnabled is false', (
    tester,
  ) async {
    int? tappedIndex;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          bottomNavigationBar: AppBottomNavBar(
            currentIndex: 0,
            isEnabled: false,
            items: const [
              AppNavItem(icon: Icons.home_rounded, label: 'Ana Sayfa'),
              AppNavItem(icon: Icons.medication_rounded, label: 'İlaçlarım'),
            ],
            onTap: (index) => tappedIndex = index,
          ),
        ),
      ),
    );

    await tester.tap(find.text('İlaçlarım'), warnIfMissed: false);
    await tester.pump();
    expect(tappedIndex, isNull);
  });
}
