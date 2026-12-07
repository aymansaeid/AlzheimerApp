import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/section_title.dart';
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
import '../widgets/latest_alert_banner.dart';
import '../widgets/patient_selector.dart';
import '../widgets/safety_status_card.dart';
import '../widgets/upcoming_meds_section.dart';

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
            // Extract patients and select active patient ID dynamically
            List<FollowedPatient>? patients;
            String? activePatientId = _selectedPatientId;

            if (state is DashboardLoaded) {
              patients = state.patients;
              activePatientId = _selectedPatientId ?? state.summary.patientId;
            } else if (state is DashboardLoading) {
              patients = state.patients;
              if (state.loadingPatientId != null) {
                activePatientId = state.loadingPatientId;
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
                    // Header greetings
                    _buildHeader(context, theme, state),
                    const SizedBox(height: 20),

                    // Render dynamic Horizontal Patient Selector if list is available
                    if (patients != null && patients.isNotEmpty) ...[
                      PatientSelector(
                        patients: patients,
                        selectedPatientId:
                            activePatientId ?? patients.first.patientId,
                        onPatientSelected: (patientId) {
                          // Tap-guard: Ignore selection click if already active or currently loading this patient ID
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
                      const SizedBox(height: 20),
                    ],

                    // Render conditional dashboard details below patient selector
                    if (state is DashboardLoading) ...[
                      if (patients == null)
                        // Show central spinner only on very first load
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 120.0),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else
                        // Show a smaller loading indicator under selector when switching patients
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 80.0),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                    ] else if (state is DashboardNoPatients ||
                        state is DashboardEmptyPatients)
                      _buildNoPatientsFallback(theme)
                    else if (state is DashboardLoaded) ...[
                      // Safety Status Widget
                      Builder(
                        builder: (context) {
                          final targetId =
                              activePatientId ?? state.summary.patientId;
                          String resolvedName = state.summary.patientName ?? '';
                          for (final p in state.patients) {
                            if (p.patientId == targetId) {
                              resolvedName = p.fullName;
                              break;
                            }
                          }
                          if (resolvedName.isEmpty &&
                              state.patients.isNotEmpty) {
                            resolvedName = state.patients.first.fullName;
                          }

                          return SafetyStatusCard(
                            patientName: resolvedName,
                            zoneStatus: state.summary.zoneStatus,
                            hasLocationData: state.summary.hasLocationData,
                            lastSeenAt: state.summary.lastSeenAt,
                            batteryLevel: state.summary.batteryLevel,
                            isCharging: state.summary.isCharging,
                            onTap: () {
                              final mapBloc = context.read<TrackerMapBloc>();
                              if (mapBloc.state.status ==
                                  TrackerMapStatus.initial) {
                                mapBloc.add(
                                  TrackerMapStarted(initialPatientId: targetId),
                                );
                              } else {
                                mapBloc.add(
                                  TrackerMapRefreshRequested(
                                    selectPatientId: targetId,
                                  ),
                                );
                              }
                              context.goNamed(
                                'caregiver_map',
                                queryParameters: {'patientId': targetId},
                              );
                            },
                          );
                        },
                      ),
                      if (state.summary.latestAlert != null &&
                          !state.summary.latestAlert!.isRead) ...[
                        const SizedBox(height: 12),
                        LatestAlertBanner(
                          alert: state.summary.latestAlert!,
                          onTap: () => _openNotifications(context, state),
                        ),
                      ],
                      const SizedBox(height: 24),
                      // Bugünkü İlaçlar başlığı
                      const SectionTitle(text: 'Günlük İlaç Uyumu'),
                      const SizedBox(height: 12),
                      // Günlük İlaçlar Özeti (Medication Compliance Card)
                      _buildMedicationComplianceCard(
                        context,
                        theme,
                        state.summary,
                      ),
                      if (state.summary.upcomingMeds.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        UpcomingMedsSection(
                          medications: state.summary.upcomingMeds,
                          onViewAllTap: () => _openMedicationsTab(
                            context,
                            state.summary.patientId,
                          ),
                          onMedicationTap: (med) =>
                              _openMedicationDetail(context, state, med),
                        ),
                      ],
                    ] else if (state is DashboardError)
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

  Widget _buildHeader(
    BuildContext context,
    ThemeData theme,
    DashboardState state,
  ) {
    // Dynamically show notification badge if patient has unread alerts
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
    DashboardLoaded state,
    MedicineLog med,
  ) {
    const emptyGuid = '00000000-0000-0000-0000-000000000000';
    if (med.id.isEmpty || med.id == emptyGuid) {
      _openMedicationsTab(context, state.summary.patientId);
      return;
    }

    final local = med.scheduledAt.toLocal();
    final dateParam =
        '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';

    context.pushNamed(
      'notification_medication_detail',
      pathParameters: {'id': med.id},
      queryParameters: {
        'patientId': state.summary.patientId,
        'isPrimaryAdmin': state.isCurrentPatientAdmin.toString(),
        'date': dateParam,
      },
      extra: med,
    );
  }

  Widget _buildMedicationComplianceCard(
    BuildContext context,
    ThemeData theme,
    DashboardSummary summary,
  ) {
    final int taken = summary.medsTakenToday;
    final int total = summary.totalMedsToday;
    final double progress = total > 0 ? taken / total : 0.0;

    if (total == 0) {
      return Card(
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.1),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openMedicationsTab(context, summary.patientId),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    Icons.medication_outlined,
                    size: 48,
                    color: theme.colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Bugün için planlanmış ilaç yok',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openMedicationsTab(context, summary.patientId),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.medication_rounded,
                      color: theme.colorScheme.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'İlaç Takip Durumu',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Bugün alınması gereken tüm ilaçlar',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '$taken / $total',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Bugünkü İlaç Uyumu',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '%${(progress * 100).toInt()}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 12,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    progress == 1.0
                        ? theme.appColors.success
                        : theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (progress == 1.0)
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      color: theme.appColors.success,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Harika! Bugünkü tüm ilaçlar alındı.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.appColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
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
