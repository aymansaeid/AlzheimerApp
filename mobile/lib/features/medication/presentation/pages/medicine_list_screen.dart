import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/features/medication/domain/entities/medicine_log.dart';
import 'package:mobile/features/medication/presentation/bloc/medicine_state.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../bloc/medicine_bloc.dart';
import '../bloc/medicine_event.dart';
import '../widgets/medication_card.dart';
import '../widgets/date_selector_bar.dart';
import '../widgets/medicine_empty_state.dart';

class MedicineListScreen extends StatefulWidget {
  final DateTime? initialDate;
  final String? initialPatientId;

  const MedicineListScreen({
    super.key,
    this.initialDate,
    this.initialPatientId,
  });

  @override
  State<MedicineListScreen> createState() => _MedicineListScreenState();
}

class _MedicineListScreenState extends State<MedicineListScreen> {
  late DateTime _selectedDate;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();

    final medicineBloc = context.read<MedicineBloc>();
    final hasExplicitPatientId =
        widget.initialPatientId != null && widget.initialPatientId!.isNotEmpty;

    if (medicineBloc.state is MedicineInitial ||
        widget.initialDate != null ||
        hasExplicitPatientId) {
      final authState = getIt<AuthBloc>().state;
      if (authState is AuthAuthenticated) {
        if (authState.user.role == 'patient') {
          medicineBloc.add(
            LoadDailyMedicinesEvent(
              authState.user.id,
              _selectedDate,
              loadMedicinesList: true,
            ),
          );
        } else if (authState.user.role == 'caregiver') {
          if (hasExplicitPatientId) {
            final targetPatientId = widget.initialPatientId!;
            _syncDashboardToPatient(targetPatientId);
            medicineBloc.add(
              LoadDailyMedicinesEvent(
                targetPatientId,
                _selectedDate,
                loadMedicinesList: true,
              ),
            );
          } else {
            try {
              final dashboardState = context.read<DashboardBloc>().state;
              if (dashboardState is DashboardLoaded) {
                medicineBloc.add(
                  LoadDailyMedicinesEvent(
                    dashboardState.summary.patientId,
                    _selectedDate,
                    loadMedicinesList: true,
                  ),
                );
              }
            } catch (_) {}
          }
        }
      }
    }

    // Jump to center roughly
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (!position.hasContentDimensions) return;
      final targetOffset = (15 * 60.0).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      _scrollController.jumpTo(targetOffset);
    });
  }

  void _syncDashboardToPatient(String targetPatientId) {
    try {
      final dashboardBloc = context.read<DashboardBloc>();
      final dashboardState = dashboardBloc.state;
      if (dashboardState is DashboardLoaded) {
        if (dashboardState.summary.patientId != targetPatientId) {
          dashboardBloc.add(SelectPatient(targetPatientId));
        }
      } else if (dashboardState is DashboardInitial ||
          dashboardState is DashboardError) {
        dashboardBloc.add(LoadDashboard(targetPatientId));
      } else if (dashboardState is DashboardLoading &&
          dashboardState.loadingPatientId != targetPatientId) {
        dashboardBloc.add(LoadDashboard(targetPatientId));
      }
    } catch (_) {}
  }

  @override
  void didUpdateWidget(covariant MedicineListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.initialDate;
    final dateChanged = incoming != null &&
        (incoming.year != _selectedDate.year ||
            incoming.month != _selectedDate.month ||
            incoming.day != _selectedDate.day);
    final patientChanged = widget.initialPatientId != null &&
        widget.initialPatientId!.isNotEmpty &&
        widget.initialPatientId != oldWidget.initialPatientId;

    if (dateChanged) {
      setState(() {
        _selectedDate = incoming;
      });
    }

    if (patientChanged) {
      final targetPatientId = widget.initialPatientId!;
      _syncDashboardToPatient(targetPatientId);
      context.read<MedicineBloc>().add(
        LoadDailyMedicinesEvent(
          targetPatientId,
          _selectedDate,
          loadMedicinesList: true,
        ),
      );
    } else if (dateChanged) {
      _loadMedicationsForDate(_selectedDate);
    }
  }

  /// Resolves the patientId from available state.
  String? _resolvePatientId() {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      if (authState.user.role == 'patient') {
        return authState.user.id;
      } else if (authState.user.role == 'caregiver') {
        try {
          final dashboardState = context.read<DashboardBloc>().state;
          if (dashboardState is DashboardLoaded) {
            return dashboardState.summary.patientId;
          }
        } catch (_) {}
      }
    }
    return null;
  }

  /// Resolves the patientId from available state and dispatches LoadDailyMedications.
  void _loadMedicationsForDate(DateTime date) {
    final patientId = _resolvePatientId();
    context.read<MedicineBloc>().add(
      LoadDailyMedicinesEvent(patientId ?? '', date),
    );
  }

  Future<void> _onRefresh({required bool isCaregiver}) {
    final completer = Completer<void>();
    final patientId = _resolvePatientId();
    context.read<MedicineBloc>().add(
      LoadDailyMedicinesEvent(
        patientId ?? '',
        _selectedDate,
        loadMedicinesList: !isCaregiver,
        silent: true,
        completer: completer,
      ),
    );
    return completer.future;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onDateSelected(DateTime date) {
    setState(() {
      _selectedDate = date;
    });
    _loadMedicationsForDate(date);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      bloc: getIt<AuthBloc>(),
      builder: (context, authState) {
        bool isCaregiver = false;
        if (authState is AuthAuthenticated) {
          isCaregiver = authState.user.role == 'caregiver';
        }

        Widget scaffold = Scaffold(
          appBar: AppBar(
            title: Text(isCaregiver ? 'İlaçlar' : 'İlaçlarım'),
            elevation: 0,
            centerTitle: false,
          ),
          body: Column(
            children: [
              DateSelectorBar(
                selectedDate: _selectedDate,
                onDateSelected: _onDateSelected,
                scrollController: _scrollController,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: BlocConsumer<MedicineBloc, MedicineState>(
                  listener: (context, state) {
                    if (state is MedicineLoaded) {
                      // Sync local date state if it was updated from outside (e.g. Nav bar tap)
                      if (_selectedDate.year != state.selectedDate.year ||
                          _selectedDate.month != state.selectedDate.month ||
                          _selectedDate.day != state.selectedDate.day) {
                        setState(() {
                          _selectedDate = state.selectedDate;
                        });

                        // Attempt to scroll back to center (today) if needed
                        final today = DateTime.now();
                        if (state.selectedDate.year == today.year &&
                            state.selectedDate.month == today.month &&
                            state.selectedDate.day == today.day) {
                          if (_scrollController.hasClients) {
                            _scrollController.animateTo(
                              15 * 60.0, // center index (15) * item width (60)
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          }
                        }
                      }
                    } else if (state is MedicineError) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(state.message),
                          backgroundColor: Colors.red,
                        ),
                      );
                    } else if (state is MedicineOperationSuccess) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(state.message),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  },
                  builder: (context, state) {
                    if (state is MedicineInitial || state is MedicineLoading) {
                      return const Center(child: CircularProgressIndicator());
                    } else if (state is MedicineLoaded) {
                      return RefreshIndicator(
                        onRefresh: () => _onRefresh(isCaregiver: isCaregiver),
                        child: state.medicines.isEmpty
                            ? LayoutBuilder(
                                builder: (context, constraints) =>
                                    SingleChildScrollView(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          minHeight: constraints.maxHeight,
                                        ),
                                        child: const MedicineEmptyState(),
                                      ),
                                    ),
                              )
                            : _buildListBuilder(state, isCaregiver),
                      );
                    } else if (state is MedicineError) {
                      return RefreshIndicator(
                        onRefresh: () => _onRefresh(isCaregiver: isCaregiver),
                        child: LayoutBuilder(
                          builder: (context, constraints) =>
                              SingleChildScrollView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24.0),
                                      child: Text(
                                        state.message,
                                        style: const TextStyle(
                                          color: Colors.red,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                        ),
                      );
                    }
                    return const Center(child: Text('Bir hata oluştu.'));
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: !isCaregiver
              ? null
              : Builder(
                  builder: (context) {
                    final state = context.watch<DashboardBloc>().state;

                    final isAdmin =
                        state is DashboardLoaded && state.isCurrentPatientAdmin;

                    if (!isAdmin) return const SizedBox.shrink();

                    return FloatingActionButton(
                      backgroundColor: Theme.of(context).primaryColor,
                      child: const Icon(Icons.add, color: Colors.white),
                      onPressed: () async {
                        final currentPatientId = state.summary.patientId;
                        final result = await context.pushNamed<bool>(
                          'caregiver_medication_form',
                          queryParameters: {
                            'patientId': currentPatientId,
                            'date': _selectedDate.toIso8601String(),
                          },
                        );
                        if (result == true && context.mounted) {
                          _loadMedicationsForDate(_selectedDate);
                        }
                      },
                    );
                  },
                ),
        );

        // For caregivers, wrap with BlocListener to auto-load medications
        // once the DashboardBloc finishes loading the selected patient
        if (isCaregiver) {
          return BlocListener<DashboardBloc, DashboardState>(
            listenWhen: (previous, current) {
              if (previous is DashboardLoaded && current is DashboardLoaded) {
                return previous.summary.patientId != current.summary.patientId;
              }
              // Only trigger if previous was not loaded AND we don't have medicines loaded/loading already
              return current is DashboardLoaded &&
                  (context.read<MedicineBloc>().state is! MedicineLoaded) &&
                  (context.read<MedicineBloc>().state is! MedicineLoading);
            },
            listener: (context, state) {
              if (state is DashboardLoaded) {
                context.read<MedicineBloc>().add(
                  LoadDailyMedicinesEvent(
                    state.summary.patientId,
                    _selectedDate,
                    loadMedicinesList: true,
                  ),
                );
              }
            },
            child: scaffold,
          );
        }

        return scaffold;
      },
    );
  }

  Widget _buildListBuilder(MedicineLoaded state, bool isCaregiver) {
    final sortedMedicines = List<MedicineLog>.from(state.medicines)
      ..sort((a, b) {
        if (a.status == 1 && b.status != 1) return 1;
        if (a.status != 1 && b.status == 1) return -1;
        return a.scheduledAt.toLocal().compareTo(b.scheduledAt.toLocal());
      });

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: sortedMedicines.length,
      itemBuilder: (context, index) {
        final medication = sortedMedicines[index];

        return MedicationCard(
          medication: medication,
          isPatient: !isCaregiver,
          onTap: () async {
            final routeName = isCaregiver
                ? 'caregiver_medication_detail'
                : 'patient_medication_detail';
            final patientId = state.patientId ?? '';

            final result = await context.pushNamed<bool>(
              routeName,
              pathParameters: {'id': medication.id},
              queryParameters: {
                if (isCaregiver) 'patientId': patientId,
                'date': _selectedDate.toIso8601String(),
              },
            );
            if (result == true && context.mounted) {
              _loadMedicationsForDate(_selectedDate);
            }
          },
          onMarkAsTaken: () {
            context.read<MedicineBloc>().add(
              MarkAsTakenEvent(id: medication.id, date: _selectedDate),
            );
          },
        );
      },
    );
  }
}
