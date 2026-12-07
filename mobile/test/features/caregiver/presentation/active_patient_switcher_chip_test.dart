import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/features/caregiver/data/models/followed_patient_model.dart';
import 'package:mobile/features/caregiver/domain/entities/dashboard_summary.dart';
import 'package:mobile/features/caregiver/domain/entities/followed_patient.dart';
import 'package:mobile/features/caregiver/presentation/bloc/dashboard_bloc.dart';
import 'package:mobile/features/caregiver/presentation/widgets/active_patient_switcher_chip.dart';

class _FakeDashboardBloc extends Cubit<DashboardState>
    implements DashboardBloc {
  final List<DashboardEvent> dispatchedEvents = [];

  _FakeDashboardBloc(super.initialState);

  @override
  void add(DashboardEvent event) {
    dispatchedEvents.add(event);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final patient1 = FollowedPatient(
    patientId: 'p1',
    fullName: 'hasta 1',
    isPrimaryAdmin: true,
    joinedAt: DateTime(2026, 12, 1),
  );
  final patient2 = FollowedPatient(
    patientId: 'p2',
    fullName: 'hasta 2',
    isPrimaryAdmin: false,
    joinedAt: DateTime(2026, 12, 2),
  );

  const summary1 = DashboardSummary(
    patientId: 'p1',
    patientName: 'hasta 1',
    medsTakenToday: 1,
    totalMedsToday: 3,
    unreadAlertCount: 0,
  );

  testWidgets('hides chip when caregiver follows only 1 patient', (tester) async {
    final bloc = _FakeDashboardBloc(
      DashboardLoaded(
        summary: summary1,
        patients: [patient1],
        isCurrentPatientAdmin: true,
      ),
    );
    addTearDown(() => unawaited(bloc.close()));

    await tester.pumpWidget(
      BlocProvider<DashboardBloc>.value(
        value: bloc,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: ActivePatientSwitcherChip(),
          ),
        ),
      ),
    );

    expect(find.text('hasta 1'), findsNothing);
  });

  testWidgets('shows active patient and dispatches SelectPatient from sheet', (
    tester,
  ) async {
    final bloc = _FakeDashboardBloc(
      DashboardLoaded(
        summary: summary1,
        patients: [patient1, patient2],
        isCurrentPatientAdmin: true,
      ),
    );
    addTearDown(() => unawaited(bloc.close()));

    await tester.pumpWidget(
      BlocProvider<DashboardBloc>.value(
        value: bloc,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: ActivePatientSwitcherChip(),
          ),
        ),
      ),
    );

    expect(find.text('hasta 1'), findsOneWidget);

    await tester.tap(find.text('hasta 1'));
    await tester.pumpAndSettle();

    expect(find.text('Hasta Seçin'), findsOneWidget);
    expect(find.text('hasta 2'), findsOneWidget);

    await tester.tap(find.text('hasta 2'));
    await tester.pumpAndSettle();

    expect(bloc.dispatchedEvents, [const SelectPatient('p2')]);
  });

  testWidgets('handles runtime List<FollowedPatientModel> without covariant orElse TypeError', (
    tester,
  ) async {
    final modelList = <FollowedPatientModel>[
      FollowedPatientModel(
        patientId: 'p1',
        fullName: 'hasta 1',
        isPrimaryAdmin: true,
        joinedAt: DateTime(2026, 12, 1),
      ),
      FollowedPatientModel(
        patientId: 'p2',
        fullName: 'hasta 2',
        isPrimaryAdmin: false,
        joinedAt: DateTime(2026, 12, 2),
      ),
    ];

    final bloc = _FakeDashboardBloc(
      DashboardLoaded(
        summary: summary1,
        patients: modelList,
        isCurrentPatientAdmin: true,
      ),
    );
    addTearDown(() => unawaited(bloc.close()));

    await tester.pumpWidget(
      BlocProvider<DashboardBloc>.value(
        value: bloc,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: ActivePatientSwitcherChip(),
          ),
        ),
      ),
    );

    expect(find.text('hasta 1'), findsOneWidget);
  });
}
