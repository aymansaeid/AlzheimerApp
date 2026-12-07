import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/widgets/app_snack_bar.dart';
import 'package:mobile/features/medication/presentation/bloc/medicine_state.dart';
import 'package:mobile/features/medication/domain/entities/medicine.dart';
import 'package:mobile/features/medication/presentation/bloc/medicine_event.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../../domain/entities/medicine_log.dart';
import '../bloc/medicine_bloc.dart';
import '../widgets/medicine_info_chip.dart';
import '../widgets/medicine_status_info_card.dart';
import '../widgets/medicine_detail_action_buttons.dart';

class MedicineDetailScreen extends StatefulWidget {
  final String medicationId;
  final MedicineLog? initialMedicationLog;
  final bool? isPrimaryAdminOverride;
  final String? patientIdOverride;
  final bool useRootFormRoute;

  const MedicineDetailScreen({
    super.key,
    required this.medicationId,
    this.initialMedicationLog,
    this.isPrimaryAdminOverride,
    this.patientIdOverride,
    this.useRootFormRoute = false,
  });

  @override
  State<MedicineDetailScreen> createState() => _MedicineDetailScreenState();
}

class _MedicineDetailScreenState extends State<MedicineDetailScreen> {
  Medicine? _medicine;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('tr_TR', null);
  }

  String _formatScheduledDate(DateTime date) {
    try {
      return DateFormat('d MMMM', 'tr_TR').format(date);
    } catch (_) {
      return DateFormat('dd.MM.yyyy').format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      bloc: getIt<AuthBloc>(),
      builder: (context, authState) {
        bool isPatient = false;
        bool isCaregiver = false;
        if (authState is AuthAuthenticated) {
          isPatient = authState.user.role == 'patient';
          isCaregiver = authState.user.role == 'caregiver';
        }

        bool isPrimaryAdmin = widget.isPrimaryAdminOverride ?? false;
        if (widget.isPrimaryAdminOverride == null && isCaregiver) {
          try {
            final dashboardState = context.watch<DashboardBloc>().state;
            isPrimaryAdmin =
                dashboardState is DashboardLoaded &&
                dashboardState.isCurrentPatientAdmin;
          } catch (_) {}
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('İlaç Detayı'),
          ),
          body: BlocConsumer<MedicineBloc, MedicineState>(
            listener: (context, state) {
              if (ModalRoute.of(context)?.isCurrent == false) {
                return;
              }
              if (state is MedicineOperationSuccess) {
                if (widget.useRootFormRoute) {
                  AppSnackBar.showSuccess(context, state.message);
                  context.pop(true);
                } else {
                  context.pop(false);
                }
                return;
              } else if (widget.useRootFormRoute && state is MedicineError) {
                AppSnackBar.showError(context, state.message);
                return;
              }
              if (state is MedicineDetailsLoaded) {
                setState(() {
                  _medicine = state.medicine;
                });
              } else if (state is MedicineLoaded) {
                try {
                  final log = state.medicines.firstWhere(
                    (m) => m.id == widget.medicationId,
                  );
                  final match = state.allMedicines.firstWhere(
                    (m) => m.id == log.medicineId,
                  );
                  setState(() {
                    _medicine = match;
                  });
                } catch (_) {
                  if (state.selectedMedicineDetails != null) {
                    setState(() {
                      _medicine = state.selectedMedicineDetails;
                    });
                  } else if (_medicine == null) {
                    final medication = state.medicines
                        .cast<MedicineLog?>()
                        .firstWhere(
                          (m) => m?.id == widget.medicationId,
                          orElse: () => null,
                        );
                    if (medication != null &&
                        medication.medicineId.isNotEmpty) {
                      context.read<MedicineBloc>().add(
                        LoadMedicineDetailsEvent(
                          medicineId: medication.medicineId,
                        ),
                      );
                    }
                  }
                }
              }
            },
            builder: (context, state) {
              MedicineLog? medication;
              const emptyGuid = '00000000-0000-0000-0000-000000000000';
              if (state is MedicineLoaded &&
                  widget.medicationId.isNotEmpty &&
                  widget.medicationId != emptyGuid) {
                final initialLog = widget.initialMedicationLog;
                final isSameDayAsInitial =
                    initialLog == null ||
                    (state.selectedDate.year ==
                            initialLog.scheduledAt.toLocal().year &&
                        state.selectedDate.month ==
                            initialLog.scheduledAt.toLocal().month &&
                        state.selectedDate.day ==
                            initialLog.scheduledAt.toLocal().day);
                if (isSameDayAsInitial) {
                  try {
                    medication = state.medicines.firstWhere(
                      (m) => m.id == widget.medicationId,
                    );
                  } catch (_) {}
                }
              }
              medication ??= widget.initialMedicationLog;

              if (medication == null) {
                if (state is MedicineLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is MedicineLoaded || state is MedicineDetailsLoaded) {
                  return const Center(child: Text('İlaç kaydı bulunamadı.'));
                }
                return const Center(child: Text('Veri bulunamadı.'));
              }

              Medicine? matchedMedicine = _medicine;
              if (matchedMedicine == null && state is MedicineLoaded) {
                matchedMedicine = state.allMedicines
                    .cast<Medicine?>()
                    .firstWhere(
                      (m) => m?.id == medication!.medicineId,
                      orElse: () => null,
                    );
              }

              final scheduledLocal = medication.scheduledAt.toLocal();
              final dateStr = _formatScheduledDate(scheduledLocal);
              final timeStr = DateFormat('HH:mm').format(scheduledLocal);
              final isFuture = scheduledLocal.isAfter(DateTime.now());

              final selectedDate = scheduledLocal;

              final instructions =
                  (medication.instructions?.trim().isNotEmpty == true)
                  ? medication.instructions!.trim()
                  : (matchedMedicine?.instructions?.trim().isNotEmpty == true
                        ? matchedMedicine!.instructions!.trim()
                        : null);

              return SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Large Pill Icon
                            Builder(
                              builder: (context) {
                                final theme = Theme.of(context);
                                final appColors = theme.appColors;
                                final isMissed = medication!.isMissed;
                                final isWarningState =
                                    medication.isDelayed ||
                                    medication.isTakenLate;

                                return Container(
                                  width: 120,
                                  height: 120,
                                  decoration: BoxDecoration(
                                    color: isMissed
                                        ? appColors.dangerContainer
                                        : isWarningState
                                        ? appColors.warningContainer
                                        : theme.colorScheme.surface,
                                    shape: BoxShape.circle,
                                    border: isMissed
                                        ? Border.all(
                                            color: appColors.dangerBorder,
                                            width: 2,
                                          )
                                        : isWarningState
                                        ? Border.all(
                                            color: appColors.warningBorder,
                                            width: 2,
                                          )
                                        : Border.all(
                                            color: theme
                                                .colorScheme
                                                .outlineVariant,
                                          ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: appColors.softShadow,
                                        blurRadius: 15,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    isMissed
                                        ? Icons.warning_amber_rounded
                                        : isWarningState
                                        ? Icons.schedule_rounded
                                        : Icons.medication,
                                    size: 64,
                                    color: isMissed
                                        ? appColors.danger
                                        : isWarningState
                                        ? appColors.warning
                                        : theme.colorScheme.primary,
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 12),

                            // Name
                            Text(
                              matchedMedicine?.name ?? medication.medicineName,
                              style: AppTextStyles.detailHeroTitle(context),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),

                            // Info Chips
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                MedicineInfoChip(
                                  icon: Icons.science,
                                  label: 'Dozaj',
                                  value: medication.dosage.trim().isNotEmpty
                                      ? medication.dosage.trim()
                                      : (matchedMedicine?.dosageForTime(
                                              '$timeStr:00',
                                            ) ??
                                            matchedMedicine?.dosage ??
                                            ''),
                                ),
                                MedicineInfoChip(
                                  icon: Icons.calendar_today,
                                  label: 'Tarih',
                                  value: dateStr,
                                ),
                                MedicineInfoChip(
                                  icon: Icons.access_time,
                                  label: 'Saat',
                                  value: timeStr,
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            // Status Info Card
                            MedicineStatusInfoCard(
                              medication: medication,
                              isFuture: isFuture,
                              isPatient: isPatient,
                            ),

                            // Instructions Card
                            if (instructions != null &&
                                instructions.isNotEmpty) ...[
                              const SizedBox(height: 24),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surface,
                                  borderRadius: AppRadius.xl,
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outlineVariant,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.info_outline,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Kullanım Talimatı',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      instructions,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(height: 1.4),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Bottom Action Buttons
                    if (isPatient || isPrimaryAdmin)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        child: MedicineDetailActionButtons(
                          medication: medication,
                          isPatient: isPatient,
                          isPrimaryAdmin: isPrimaryAdmin,
                          isFuture: isFuture,
                          selectedDate: selectedDate,
                          patientIdOverride: widget.patientIdOverride,
                          useRootFormRoute: widget.useRootFormRoute,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
