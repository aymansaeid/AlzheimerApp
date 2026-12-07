import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/widgets/app_error_view.dart';
import 'package:mobile/core/widgets/app_snack_bar.dart';
import 'package:mobile/features/medication/domain/entities/medicine_log.dart';
import 'package:mobile/features/medication/presentation/bloc/medicine_state.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../caregiver/presentation/bloc/dashboard_bloc.dart';
import '../../../caregiver/presentation/widgets/active_patient_switcher_chip.dart';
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
  bool _isCenteringToday = false;
  bool _isTodayOffScreen = false;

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

    _scrollController.addListener(_onDateBarScroll);

    // Center today in the date selector bar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToToday(animate: false);
      _onDateBarScroll();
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
    final dateChanged =
        incoming != null &&
        (incoming.year != _selectedDate.year ||
            incoming.month != _selectedDate.month ||
            incoming.day != _selectedDate.day);
    final patientChanged =
        widget.initialPatientId != null &&
        widget.initialPatientId!.isNotEmpty &&
        widget.initialPatientId != oldWidget.initialPatientId;

    if (dateChanged) {
      setState(() {
        _selectedDate = incoming;
      });
      if (_isToday(incoming)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToToday(animate: true);
        });
      }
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
        completer: completer,
      ),
    );
    return completer.future;
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onDateBarScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onDateBarScroll() {
    if (!mounted || !_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (!position.hasContentDimensions || !position.hasViewportDimension) {
      return;
    }

    const todayStart =
        DateSelectorBar.todayIndex * DateSelectorBar.itemExtent +
        DateSelectorBar.itemHorizontalMargin;
    const todayEnd = todayStart + DateSelectorBar.itemWidth;

    final visibleStart = position.pixels;
    final visibleEnd = position.pixels + position.viewportDimension;
    final isOffScreen = todayEnd <= visibleStart || todayStart >= visibleEnd;

    if (isOffScreen != _isTodayOffScreen) {
      setState(() {
        _isTodayOffScreen = isOffScreen;
      });
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  bool _isToday(DateTime date) {
    return _isSameDay(date, DateTime.now());
  }

  double? _computeTargetOffsetForDate(DateTime date) {
    if (!mounted || !_scrollController.hasClients) return null;
    final position = _scrollController.position;
    if (!position.hasContentDimensions || !position.hasViewportDimension) {
      return null;
    }

    final index = DateSelectorBar.indexForDate(date);
    if (index == null) return null;

    final itemCenter =
        index * DateSelectorBar.itemExtent + DateSelectorBar.itemExtent / 2;
    return (itemCenter - position.viewportDimension / 2).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
  }

  double? _computeTodayTargetOffset() {
    return _computeTargetOffsetForDate(DateTime.now());
  }

  bool _needsScrollToToday() {
    final targetOffset = _computeTodayTargetOffset();
    if (targetOffset == null) return false;
    return (_scrollController.position.pixels - targetOffset).abs() >= 1.0;
  }

  Future<void> _scrollToDate(DateTime date, {bool animate = true}) async {
    final targetOffset = _computeTargetOffsetForDate(date);
    if (targetOffset == null) return;

    if (animate) {
      await _scrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _scrollController.jumpTo(targetOffset);
    }
  }

  Future<void> _scrollToToday({bool animate = true}) {
    return _scrollToDate(DateTime.now(), animate: animate);
  }

  void _centerTodayAndRevealList() {
    if (!_needsScrollToToday()) return;
    setState(() {
      _isCenteringToday = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _scrollToToday(animate: true);
      if (mounted) {
        setState(() {
          _isCenteringToday = false;
        });
      }
    });
  }

  void _onDateSelected(DateTime date, {bool centerSelected = true}) {
    setState(() {
      _selectedDate = date;
      if (!_isToday(date)) {
        _isCenteringToday = false;
      }
    });
    _loadMedicationsForDate(date);
    if (centerSelected) {
      _scrollToDate(date, animate: true);
    }
  }

  void _goToToday() {
    if (!_isToday(_selectedDate)) {
      final today = DateTime.now();
      _onDateSelected(today, centerSelected: false);
      if (!_isCenteringToday) {
        _centerTodayAndRevealList();
      }
    } else {
      // Today is already selected; only re-center the date bar without a backend request
      _scrollToToday(animate: true);
    }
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
            actions: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: (!_isToday(_selectedDate) || _isTodayOffScreen)
                    ? Padding(
                        key: const ValueKey('go_to_today_button'),
                        padding: const EdgeInsets.only(right: 12),
                        child: TextButton.icon(
                          onPressed: _goToToday,
                          icon: const Icon(Icons.today, size: 18),
                          label: const Text('Bugüne Git'),
                          style: AppButtonStyles.pillTintedText(context),
                        ),
                      )
                    : const SizedBox.shrink(key: ValueKey('empty_today_slot')),
              ),
              if (isCaregiver) const ActivePatientSwitcherChip(),
            ],
          ),
          body: Column(
            children: [
              const SizedBox(height: 8),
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
                      if (!_isSameDay(_selectedDate, state.selectedDate)) {
                        setState(() {
                          _selectedDate = state.selectedDate;
                        });
                      }

                      // Ensure today is centered in the date selector bar before showing the list
                      if (_isToday(state.selectedDate) && !_isCenteringToday) {
                        _centerTodayAndRevealList();
                      }
                    } else if (state is MedicineError) {
                      if (_isCenteringToday) {
                        setState(() {
                          _isCenteringToday = false;
                        });
                      }
                      AppSnackBar.showError(context, state.message);
                    } else if (state is MedicineOperationSuccess) {
                      AppSnackBar.showSuccess(context, state.message);
                    }
                  },
                  builder: (context, state) {
                    if (state is MedicineInitial ||
                        state is MedicineLoading ||
                        (state is MedicineLoaded && _isCenteringToday)) {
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
                            : Column(
                                children: [
                                  _buildDailySummaryStrip(context, state.medicines),
                                  Expanded(
                                    child: _buildListBuilder(state, isCaregiver),
                                  ),
                                ],
                              ),
                      );
                    } else if (state is MedicineError) {
                      return RefreshIndicator(
                        onRefresh: () => _onRefresh(isCaregiver: isCaregiver),
                        child: LayoutBuilder(
                          builder: (context, constraints) =>
                              SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: AppErrorView(
                                    message: state.message,
                                    onRetry: () =>
                                        _onRefresh(isCaregiver: isCaregiver),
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
                      child: const Icon(Icons.add),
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
              if (current is! DashboardLoaded) return false;
              final medState = context.read<MedicineBloc>().state;
              if (medState is MedicineLoaded) {
                return medState.patientId != current.summary.patientId;
              }
              if (medState is MedicineLoading) {
                return false;
              }
              return true;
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

  Widget _buildDailySummaryStrip(
    BuildContext context,
    List<MedicineLog> medicines,
  ) {
    final total = medicines.length;
    final taken = medicines.where((m) => m.status == 1).length;
    final missed = medicines.where((m) => m.status == 2).length;
    final progress = total > 0 ? (taken / total).clamp(0.0, 1.0) : 0.0;
    final isCompleted = total > 0 && taken >= total;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = theme.appColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: AppCardStyles.surfaceShape(context),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$taken / $total alındı',
                      style: AppTextStyles.cardTitle(context),
                    ),
                  ),
                  if (missed > 0) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: appColors.danger.withValues(alpha: 0.12),
                        borderRadius: AppRadius.full,
                      ),
                      child: Text(
                        '$missed kaçırıldı',
                        style: AppTextStyles.badgeLabel(
                          context,
                          color: appColors.danger,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Text(
                    '%${(progress * 100).toInt()}',
                    style: AppTextStyles.badgeLabel(
                      context,
                      color: isCompleted
                          ? appColors.success
                          : colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: AppRadius.full,
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: colorScheme.primaryContainer.withValues(
                    alpha: 0.6,
                  ),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isCompleted ? appColors.success : colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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
