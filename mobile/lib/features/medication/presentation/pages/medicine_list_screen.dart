import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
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
import '../utils/date_bar_scroll_controller.dart';
import '../widgets/date_selector_bar.dart';
import '../widgets/medicine_add_fab.dart';
import '../widgets/medicine_daily_list_view.dart';
import '../widgets/medicine_daily_summary_strip.dart';
import '../widgets/medicine_empty_state.dart';
import '../widgets/medicine_go_to_today_button.dart';
import '../widgets/medicine_scroll_refresh_placeholder.dart';
import 'medicine_detail_screen.dart';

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
  late final DateBarScrollController _dateBarController;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();
    _loadInitialRouteData();
    _dateBarController = DateBarScrollController()
      ..addListener(_onDateBarControllerChanged)
      ..init();
  }

  void _loadInitialRouteData() {
    final medicineBloc = context.read<MedicineBloc>();
    final hasExplicitPatientId =
        widget.initialPatientId != null && widget.initialPatientId!.isNotEmpty;

    if (medicineBloc.state is MedicineInitial ||
        widget.initialDate != null ||
        hasExplicitPatientId) {
      _syncAndLoadForPatient(
        explicitPatientId: hasExplicitPatientId
            ? widget.initialPatientId
            : null,
        date: _selectedDate,
        loadMedicinesList: true,
      );
    }
  }

  void _onDateBarControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant MedicineListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.initialDate;
    final dateChanged =
        incoming != null &&
        !DateBarScrollController.isSameDay(incoming, _selectedDate);
    final patientChanged =
        widget.initialPatientId != null &&
        widget.initialPatientId!.isNotEmpty &&
        widget.initialPatientId != oldWidget.initialPatientId;

    if (dateChanged) {
      setState(() => _selectedDate = incoming);
      if (DateBarScrollController.isToday(incoming)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _dateBarController.scrollToToday(animate: true);
        });
      }
    }

    if (patientChanged) {
      _syncAndLoadForPatient(
        explicitPatientId: widget.initialPatientId,
        date: _selectedDate,
        loadMedicinesList: true,
      );
    } else if (dateChanged) {
      _loadMedicationsForDate(_selectedDate);
    }
  }

  void _syncAndLoadForPatient({
    String? explicitPatientId,
    required DateTime date,
    required bool loadMedicinesList,
  }) {
    final targetId = explicitPatientId ?? _resolvePatientId();
    if (targetId == null || targetId.isEmpty) return;

    if (explicitPatientId != null) {
      _syncDashboardToPatient(explicitPatientId);
    }
    context.read<MedicineBloc>().add(
      LoadDailyMedicinesEvent(
        targetId,
        date,
        loadMedicinesList: loadMedicinesList,
      ),
    );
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
          dashboardState is DashboardError ||
          (dashboardState is DashboardLoading &&
              dashboardState.loadingPatientId != targetPatientId)) {
        dashboardBloc.add(LoadDashboard(targetPatientId));
      }
    } catch (_) {}
  }

  String? _resolvePatientId() {
    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) return null;

    if (authState.user.role == 'patient') {
      return authState.user.id;
    }
    if (authState.user.role == 'caregiver') {
      try {
        final dashboardState = context.read<DashboardBloc>().state;
        if (dashboardState is DashboardLoaded) {
          return dashboardState.summary.patientId;
        }
      } catch (_) {}
    }
    return null;
  }

  void _loadMedicationsForDate(DateTime date) {
    context.read<MedicineBloc>().add(
      LoadDailyMedicinesEvent(_resolvePatientId() ?? '', date),
    );
  }

  Future<void> _onRefresh({required bool isCaregiver}) {
    final completer = Completer<void>();
    context.read<MedicineBloc>().add(
      LoadDailyMedicinesEvent(
        _resolvePatientId() ?? '',
        _selectedDate,
        loadMedicinesList: !isCaregiver,
        completer: completer,
      ),
    );
    return completer.future;
  }

  @override
  void dispose() {
    _dateBarController
      ..removeListener(_onDateBarControllerChanged)
      ..dispose();
    super.dispose();
  }

  void _onDateSelected(DateTime date, {bool centerSelected = true}) {
    setState(() => _selectedDate = date);
    if (!DateBarScrollController.isToday(date)) {
      _dateBarController.clearCentering();
    }
    _loadMedicationsForDate(date);
    if (centerSelected) {
      _dateBarController.scrollToDate(date, animate: true);
    }
  }

  void _goToToday() {
    _dateBarController.goToToday(
      selectedDate: _selectedDate,
      onSelectToday: (today) => _onDateSelected(today, centerSelected: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCaregiver = context.select<AuthBloc, bool>(
      (bloc) =>
          bloc.state is AuthAuthenticated &&
          (bloc.state as AuthAuthenticated).user.role == 'caregiver',
    );

    final scaffold = Scaffold(
      appBar: _buildAppBar(isCaregiver),
      body: _buildBody(isCaregiver),
      floatingActionButton: isCaregiver
          ? MedicineAddFab(
              selectedDate: _selectedDate,
              onAdded: () => _loadMedicationsForDate(_selectedDate),
            )
          : null,
    );

    return isCaregiver
        ? _wrapWithDashboardListener(scaffold)
        : scaffold;
  }

  AppBar _buildAppBar(bool isCaregiver) {
    return AppBar(
      title: Text(isCaregiver ? 'İlaçlar' : 'İlaçlarım'),
      elevation: 0,
      centerTitle: false,
      actions: [
        MedicineGoToTodayButton(
          visible:
              !DateBarScrollController.isToday(_selectedDate) ||
              _dateBarController.isTodayOffScreen,
          onPressed: _goToToday,
        ),
        if (isCaregiver) const ActivePatientSwitcherChip(),
      ],
    );
  }

  Widget _buildBody(bool isCaregiver) {
    return Column(
      children: [
        const SizedBox(height: 8),
        DateSelectorBar(
          selectedDate: _selectedDate,
          onDateSelected: _onDateSelected,
          scrollController: _dateBarController.scrollController,
        ),
        const SizedBox(height: 16),
        Expanded(
          child: BlocConsumer<MedicineBloc, MedicineState>(
            listener: _onMedicineStateChanged,
            builder: (context, state) =>
                _buildMedicineStateContent(context, state, isCaregiver),
          ),
        ),
      ],
    );
  }

  void _onMedicineStateChanged(BuildContext context, MedicineState state) {
    if (state is MedicineLoaded) {
      if (!DateBarScrollController.isSameDay(_selectedDate, state.selectedDate)) {
        setState(() => _selectedDate = state.selectedDate);
      }
      if (DateBarScrollController.isToday(state.selectedDate) &&
          !_dateBarController.isCenteringToday) {
        _dateBarController.centerTodayAndRevealList();
      }
    } else if (state is MedicineError) {
      _dateBarController.clearCentering();
      AppSnackBar.showError(context, state.message);
    } else if (state is MedicineOperationSuccess) {
      AppSnackBar.showSuccess(context, state.message);
    }
  }

  Widget _buildMedicineStateContent(
    BuildContext context,
    MedicineState state,
    bool isCaregiver,
  ) {
    if (state is MedicineInitial ||
        state is MedicineLoading ||
        (state is MedicineLoaded && _dateBarController.isCenteringToday)) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is MedicineLoaded) {
      if (state.medicines.isEmpty) {
        return MedicineScrollRefreshPlaceholder(
          onRefresh: () => _onRefresh(isCaregiver: isCaregiver),
          child: const MedicineEmptyState(),
        );
      }
      return RefreshIndicator(
        onRefresh: () => _onRefresh(isCaregiver: isCaregiver),
        child: Column(
          children: [
            MedicineDailySummaryStrip(medicines: state.medicines),
            Expanded(
              child: MedicineDailyListView(
                medicines: state.medicines,
                isCaregiver: isCaregiver,
                onMedicationTap: (medication) => _openMedicationDetail(
                  context,
                  medication: medication,
                  patientId: state.patientId ?? '',
                  isCaregiver: isCaregiver,
                ),
                onMarkAsTaken: (medication) {
                  context.read<MedicineBloc>().add(
                    MarkAsTakenEvent(id: medication.id, date: _selectedDate),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    if (state is MedicineError) {
      return MedicineScrollRefreshPlaceholder(
        onRefresh: () => _onRefresh(isCaregiver: isCaregiver),
        child: AppErrorView(
          message: state.message,
          onRetry: () => _onRefresh(isCaregiver: isCaregiver),
        ),
      );
    }

    return const Center(child: Text('Bir hata oluştu.'));
  }

  Widget _wrapWithDashboardListener(Widget child) {
    return BlocListener<DashboardBloc, DashboardState>(
      listenWhen: (previous, current) {
        if (current is! DashboardLoaded) return false;
        final medState = context.read<MedicineBloc>().state;
        if (medState is MedicineLoaded) {
          return medState.patientId != current.summary.patientId;
        }
        return medState is! MedicineLoading;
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
      child: child,
    );
  }

  Future<void> _openMedicationDetail(
    BuildContext context, {
    required MedicineLog medication,
    required String patientId,
    required bool isCaregiver,
  }) async {
    final routeName = isCaregiver
        ? 'caregiver_medication_detail'
        : 'patient_medication_detail';
    final medicineBloc = context.read<MedicineBloc>();
    bool? isPrimaryAdmin;
    if (isCaregiver) {
      try {
        final dashboardState = context.read<DashboardBloc>().state;
        isPrimaryAdmin =
            dashboardState is DashboardLoaded &&
            dashboardState.isCurrentPatientAdmin;
      } catch (_) {}
    }

    final result = await context.pushNamed<bool>(
      routeName,
      pathParameters: {'id': medication.id},
      queryParameters: {
        if (isCaregiver) 'patientId': patientId,
        if (isCaregiver && isPrimaryAdmin != null)
          'isPrimaryAdmin': isPrimaryAdmin.toString(),
        'date': _selectedDate.toIso8601String(),
      },
      extra: MedicineDetailRouteArgs(
        bloc: medicineBloc,
        initialLog: medication,
      ),
    );
    if (result == true && context.mounted) {
      _loadMedicationsForDate(_selectedDate);
    }
  }
}
