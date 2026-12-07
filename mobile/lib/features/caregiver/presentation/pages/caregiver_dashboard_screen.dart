import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/followed_patient.dart';
import '../../../medication/domain/entities/medicine_log.dart';
import '../../../medication/presentation/bloc/medicine_bloc.dart';
import '../../../medication/presentation/bloc/medicine_event.dart';
import '../bloc/dashboard_bloc.dart';
import '../../../map_viewer/presentation/bloc/tracker_map_bloc.dart';
import '../../../map_viewer/presentation/bloc/tracker_map_event.dart';
import '../../../map_viewer/presentation/bloc/tracker_map_state.dart';
import '../widgets/dashboard_medicine_card.dart';
import '../widgets/dashboard_skeleton.dart';
import '../widgets/latest_alert_banner.dart';
import '../widgets/patient_selector.dart';
import '../widgets/safety_status_card.dart';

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
    final theme = Theme.of(context);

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

            return RefreshIndicator(
              onRefresh: () async {
                context.read<DashboardBloc>().add(
                  LoadDashboard(_selectedPatientId),
                );
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    _buildHeader(context, theme, state),
                    const SizedBox(height: 16),

                    if (patients != null && patients.length > 1) ...[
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

                    if (isSwitchingPatient) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: const LinearProgressIndicator(minHeight: 3),
                      ),
                      const SizedBox(height: 10),
                    ],

                    if (state is DashboardLoading && activeSummary == null)
                      const DashboardSkeleton()
                    else if (state is DashboardNoPatients ||
                        state is DashboardEmptyPatients)
                      _buildNoPatientsFallback(theme)
                    else if (activeSummary != null)
                      _buildDashboardContent(
                        context: context,
                        summary: activeSummary,
                        patients: patients ?? const [],
                        isCurrentAdmin: isCurrentAdmin,
                        isSwitchingPatient: isSwitchingPatient,
                        state: state,
                      )
                    else if (state is DashboardError)
                      _buildErrorView(theme, state.message),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDashboardContent({
    required BuildContext context,
    required DashboardSummary summary,
    required List<FollowedPatient> patients,
    required bool isCurrentAdmin,
    required bool isSwitchingPatient,
    required DashboardState state,
  }) {
    final targetId = summary.patientId;
    String resolvedName = summary.patientName ?? '';
    String? resolvedPhotoUrl = summary.profilePhotoUrl;

    for (final p in patients) {
      if (p.patientId == targetId) {
        if (p.fullName.isNotEmpty) {
          resolvedName = p.fullName;
        }
        resolvedPhotoUrl ??= p.profilePhotoUrl;
        break;
      }
    }
    if (resolvedName.isEmpty && patients.isNotEmpty) {
      resolvedName = patients.first.fullName;
      resolvedPhotoUrl ??= patients.first.profilePhotoUrl;
    }

    return AnimatedOpacity(
      opacity: isSwitchingPatient ? 0.65 : 1.0,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(
        ignoring: isSwitchingPatient,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (summary.latestAlert != null && !summary.latestAlert!.isRead) ...[
              LatestAlertBanner(
                alert: summary.latestAlert!,
                onTap: () => _openNotifications(context, state),
              ),
              const SizedBox(height: 14),
            ],
            SafetyStatusCard(
              patientName: resolvedName,
              profilePhotoUrl: resolvedPhotoUrl,
              showPatientHeader: patients.length <= 1,
              latitude: summary.lastLatitude,
              longitude: summary.lastLongitude,
              zoneStatus: summary.zoneStatus,
              lastSeenAt: summary.lastSeenAt,
              batteryLevel: summary.batteryLevel,
              isCharging: summary.isCharging,
              onTap: () {
                final mapBloc = context.read<TrackerMapBloc>();
                if (mapBloc.state.status == TrackerMapStatus.initial) {
                  mapBloc.add(TrackerMapStarted(initialPatientId: targetId));
                } else {
                  mapBloc.add(
                    TrackerMapRefreshRequested(selectPatientId: targetId),
                  );
                }
                context.goNamed(
                  'caregiver_map',
                  queryParameters: {'patientId': targetId},
                );
              },
            ),
            const SizedBox(height: 16),
            DashboardMedicineCard(
              taken: summary.medsTakenToday,
              total: summary.totalMedsToday,
              upcomingMeds: summary.upcomingMeds,
              onViewAllTap: () => _openMedicationsTab(context, targetId),
              onMedicationTap: (med) => _openMedicationDetail(
                context,
                targetId,
                isCurrentAdmin,
                med,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ThemeData theme,
    DashboardState state,
  ) {
    final bool hasAlerts =
        state is DashboardLoaded && state.summary.unreadAlertCount > 0;
    final int alertCount = state is DashboardLoaded
        ? state.summary.unreadAlertCount
        : 0;

    return Row(
      children: [
        Expanded(
          child: BlocBuilder<AuthBloc, AuthState>(
            builder: (context, authState) {
              String caregiverName = 'Bakıcı';
              if (authState is AuthAuthenticated) {
                caregiverName = authState.user.fullName;
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Merhaba,', style: theme.textTheme.bodyMedium),
                  Text(
                    '$caregiverName 👋',
                    style: theme.textTheme.headlineLarge,
                  ),
                ],
              );
            },
          ),
        ),
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _openNotifications(context, state),
            child: Stack(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.notifications_outlined,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (hasAlerts)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$alertCount',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onError,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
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

  Widget _buildNoPatientsFallback(ThemeData theme) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.supervised_user_circle_rounded,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Takip Edilen Hasta Bulunmuyor',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Hastanızın güvenlik durumunu ve bugünkü ilaç uyumunu takip edebilmek için lütfen önce takip ettiğiniz hastalar arasına ekleme yapın.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  context.go('/caregiver_setup');
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.person_add_rounded),
                label: const Text('Hasta İlişkisi Ekle'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorView(ThemeData theme, String errorMessage) {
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
