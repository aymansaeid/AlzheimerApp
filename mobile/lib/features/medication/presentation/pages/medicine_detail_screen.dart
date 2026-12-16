import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/widgets/app_snack_bar.dart';
import 'package:mobile/features/medication/presentation/bloc/medicine_state.dart';
import 'package:mobile/features/medication/domain/entities/medicine.dart';
import 'package:mobile/features/medication/presentation/bloc/medicine_event.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../../domain/entities/medicine_log.dart';
import '../bloc/medicine_bloc.dart';
import '../widgets/medicine_detail_action_buttons.dart';
import '../widgets/medicine_detail_hero_header.dart';
import '../widgets/medicine_info_chips_row.dart';
import '../widgets/medicine_instructions_card.dart';
import '../widgets/medicine_status_info_card.dart';

/// Extra arguments passed when navigating to [MedicineDetailScreen] on the root navigator.
class MedicineDetailRouteArgs {
  final MedicineBloc? bloc;
  final MedicineLog? initialLog;

  const MedicineDetailRouteArgs({this.bloc, this.initialLog});
}

class MedicineDetailScreen extends StatefulWidget {
  final String medicationId;
  final MedicineLog? initialMedicationLog;
  final bool? isPrimaryAdminOverride;
  final String? patientIdOverride;
  final bool useRootFormRoute;
  final bool fallbackPrevDay;

  const MedicineDetailScreen({
    super.key,
    required this.medicationId,
    this.initialMedicationLog,
    this.isPrimaryAdminOverride,
    this.patientIdOverride,
    this.useRootFormRoute = false,
    this.fallbackPrevDay = false,
  });

  @override
  State<MedicineDetailScreen> createState() => _MedicineDetailScreenState();
}

class _MedicineDetailScreenState extends State<MedicineDetailScreen> {
  Medicine? _medicine;
  bool _didTryPreviousDayFallback = false;
  bool _didRedirectToListFallback = false;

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
                final hasMatchedLog = state.medicines.any(
                  (m) => m.id == widget.medicationId,
                );

                // Push bildiriminden açılışta tahmin edilen günde log bulunamazsa
                // (ör. ertesi gün aynı saatten sonra tıklandıysa) bir önceki günü
                // kontrol et; orada da yoksa güvenli olarak ilaç listesine düş.
                if (widget.fallbackPrevDay &&
                    widget.initialMedicationLog == null &&
                    !hasMatchedLog) {
                  if (!_didTryPreviousDayFallback) {
                    _didTryPreviousDayFallback = true;
                    final patientId =
                        widget.patientIdOverride ?? state.patientId ?? '';
                    if (patientId.isNotEmpty) {
                      context.read<MedicineBloc>().add(
                        LoadDailyMedicinesEvent(
                          patientId,
                          state.selectedDate.subtract(const Duration(days: 1)),
                          loadMedicinesList: true,
                        ),
                      );
                      return;
                    }
                  }
                  if (!_didRedirectToListFallback) {
                    _didRedirectToListFallback = true;
                    final patientId =
                        widget.patientIdOverride ?? state.patientId;
                    context.goNamed(
                      'caregiver_medications',
                      queryParameters: {
                        if (patientId != null && patientId.isNotEmpty)
                          'patientId': patientId,
                      },
                    );
                    return;
                  }
                }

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
                if (state is MedicineLoading ||
                    (widget.fallbackPrevDay && !_didRedirectToListFallback)) {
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
                            MedicineDetailHeroHeader(
                              medicineName:
                                  matchedMedicine?.name ??
                                  medication.medicineName,
                              isMissed: medication.isMissed,
                              isWarningState:
                                  medication.isDelayed ||
                                  medication.isTakenLate,
                            ),
                            const SizedBox(height: 24),

                            // Info Chips
                            MedicineInfoChipsRow(
                              dosage: medication.dosage.trim().isNotEmpty
                                  ? medication.dosage.trim()
                                  : (matchedMedicine?.dosageForTime(
                                          '$timeStr:00',
                                        ) ??
                                        matchedMedicine?.dosage ??
                                        ''),
                              dateText: dateStr,
                              timeText: timeStr,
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
                              MedicineInstructionsCard(
                                instructions: instructions,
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
