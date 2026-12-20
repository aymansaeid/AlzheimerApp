import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/tab_scroll_to_top_scope.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/followed_patient.dart';
import '../../../medication/domain/entities/medicine_log.dart';
import '../../../medication/presentation/bloc/medicine_bloc.dart';
import '../../../medication/presentation/bloc/medicine_event.dart';
import '../bloc/dashboard_bloc.dart';
import '../../../map_viewer/presentation/bloc/tracker_map_bloc.dart';
import '../../../map_viewer/presentation/bloc/tracker_map_event.dart';
import '../../../map_viewer/presentation/bloc/tracker_map_state.dart';
import '../widgets/dashboard_content_view.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/dashboard_no_patients_card.dart';
import '../widgets/dashboard_skeleton.dart';
import '../widgets/patient_selector.dart';
import '../widgets/patient_switching_indicator.dart';

class CaregiverDashboardScreen extends StatefulWidget {
  const CaregiverDashboardScreen({super.key});

  @override
  State<CaregiverDashboardScreen> createState() =>
      _CaregiverDashboardScreenState();
}

class _CaregiverDashboardScreenState extends State<CaregiverDashboardScreen> {
  String? _selectedPatientId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<DashboardBloc, DashboardState>(
          listener: (context, state) {
            if (state is DashboardLoaded) {
              setState(() {
                _selectedPatientId = state.summary.patientId;
              });
            } else if (state is DashboardEmptyPatients) {
              context.go('/caregiver_setup');
            }
          },
          builder: (context, state) {
            List<FollowedPatient>? patients;
            String? activePatientId = _selectedPatientId;
            DashboardSummary? activeSummary;
            bool isSwitchingPatient = false;
            bool isCurrentAdmin = false;

            if (state is DashboardLoaded) {
              patients = state.patients;
              activePatientId = _selectedPatientId ?? state.summary.patientId;
              activeSummary = state.summary;
              isCurrentAdmin = state.isCurrentPatientAdmin;
            } else if (state is DashboardLoading) {
              patients = state.patients;
              if (state.loadingPatientId != null) {
                activePatientId = state.loadingPatientId;
              }
              if (state.previousSummary != null) {
                activeSummary = state.previousSummary;
                isSwitchingPatient = true;
                isCurrentAdmin = state.isCurrentPatientAdmin;
              }
            } else if (state is DashboardError) {
              patients = state.patients;
            }

            final bool showSkeleton =
                state is DashboardLoading && activeSummary == null;

            return RefreshIndicator(
              onRefresh: () async {
                context.read<DashboardBloc>().add(
                  LoadDashboard(_selectedPatientId),
                );
              },
              child: TabScrollToTopListener(
                builder: (context, scrollController) => SingleChildScrollView(
                  controller: scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      DashboardHeader(
                        unreadAlertCount: state is DashboardLoaded
                            ? state.summary.unreadAlertCount
                            : 0,
                        onNotificationsTap: () =>
                            _openNotifications(context, state),
                      ),
                      const SizedBox(height: 16),

                      if (!showSkeleton &&
                          patients != null &&
                          patients.length > 1) ...[
                        PatientSelector(
                          patients: patients,
                          selectedPatientId:
                              activePatientId ?? patients.first.patientId,
                          onPatientSelected: (patientId) {
                            final String currentActive =
                                activePatientId ?? patients!.first.patientId;
                            if (currentActive == patientId) return;

                            setState(() {
                              _selectedPatientId = patientId;
                            });
                            context.read<DashboardBloc>().add(
                              SelectPatient(patientId),
                            );
                          },
                        ),
                        const SizedBox(height: 14),
                      ],

                      if (isSwitchingPatient) const PatientSwitchingIndicator(),

                      if (showSkeleton)
                        const DashboardSkeleton()
                      else if (state is DashboardNoPatients ||
                          state is DashboardEmptyPatients)
                        DashboardNoPatientsCard(
                          onAddPatientTap: () => context.go('/caregiver_setup'),
                        )
                      else if (activeSummary != null)
                        DashboardContentView(
                          summary: activeSummary,
                          patients: patients ?? const [],
                          isSwitchingPatient: isSwitchingPatient,
                          onAlertTap: () => _openNotifications(context, state),
                          onSafetyCardTap: (patientId) =>
                              _openMapTab(context, patientId),
                          onViewAllMedsTap: (patientId) =>
                              _openMedicationsTab(context, patientId),
                          onMedicationTap: (patientId, med) =>
                              _openMedicationDetail(
                                context,
                                patientId,
                                isCurrentAdmin,
                                med,
                              ),
                        )
                      else if (state is DashboardError)
                        _buildErrorView(state.message),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openMapTab(BuildContext context, String patientId) {
    final mapBloc = context.read<TrackerMapBloc>();
    if (mapBloc.state.status == TrackerMapStatus.initial) {
      mapBloc.add(TrackerMapStarted(initialPatientId: patientId));
    } else {
      mapBloc.add(TrackerMapRefreshRequested(selectPatientId: patientId));
    }
    context.goNamed(
      'caregiver_map',
      queryParameters: {'patientId': patientId},
    );
  }

  void _openNotifications(BuildContext context, DashboardState state) {
    final String? targetPatientId =
        _selectedPatientId ??
        (state is DashboardLoaded ? state.summary.patientId : null);
    if (targetPatientId == null || targetPatientId.isEmpty) return;

    String? patientName;
    if (state is DashboardLoaded) {
      patientName = state.summary.patientName;
      for (final p in state.patients) {
        if (p.patientId == targetPatientId) {
          patientName = p.fullName;
          break;
        }
      }
    }

    final bool isPrimaryAdmin = state is DashboardLoaded
        ? state.isCurrentPatientAdmin
        : false;

    context.pushNamed(
      'caregiver_notifications',
      queryParameters: {
        'patientId': targetPatientId,
        'isPrimaryAdmin': isPrimaryAdmin.toString(),
        if (patientName != null && patientName.isNotEmpty)
          'patientName': patientName,
      },
    );
  }

  void _openMedicationsTab(BuildContext context, String patientId) {
    context.read<MedicineBloc>().add(
      LoadDailyMedicinesEvent(patientId, DateTime.now()),
    );
    context.goNamed('caregiver_medications');
  }

  void _openMedicationDetail(
    BuildContext context,
    String patientId,
    bool isPrimaryAdmin,
    MedicineLog med,
  ) {
    const emptyGuid = '00000000-0000-0000-0000-000000000000';
    if (med.id.isEmpty || med.id == emptyGuid) {
      _openMedicationsTab(context, patientId);
      return;
    }

    final local = med.scheduledAt.toLocal();
    final dateParam =
        '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';

    context.pushNamed(
      'notification_medication_detail',
      pathParameters: {'id': med.id},
      queryParameters: {
        'patientId': patientId,
        'isPrimaryAdmin': isPrimaryAdmin.toString(),
        'date': dateParam,
      },
      extra: med,
    );
  }

  Widget _buildErrorView(String errorMessage) {
    return AppErrorView(
      message: errorMessage,
      padding: const EdgeInsets.symmetric(vertical: 60.0),
      onRetry: () {
        context.read<DashboardBloc>().add(
          LoadDashboard(_selectedPatientId),
        );
      },
    );
  }
}
