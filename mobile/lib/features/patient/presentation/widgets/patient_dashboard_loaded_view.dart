import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/tab_scroll_to_top_scope.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../medication/domain/usecases/get_medicines_usecase.dart';
import '../bloc/patient_dashboard_bloc.dart';
import 'patient_dashboard_header.dart';
import 'patient_loved_ones_section.dart';
import 'patient_medications_section.dart';
import 'slide_to_sos_button.dart';

class PatientDashboardLoadedView extends StatefulWidget {
  final PatientDashboardLoaded state;

  const PatientDashboardLoadedView({
    super.key,
    required this.state,
  });

  @override
  State<PatientDashboardLoadedView> createState() =>
      _PatientDashboardLoadedViewState();
}

class _PatientDashboardLoadedViewState
    extends State<PatientDashboardLoadedView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void didUpdateWidget(covariant PatientDashboardLoadedView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.state.isSendingSos && widget.state.isSendingSos) {
      _scrollToTop();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (!mounted ||
        !_scrollController.hasClients ||
        _scrollController.offset <= 0) {
      return;
    }

    unawaited(
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final dashboard = state.dashboardData;

    return RefreshIndicator(
      notificationPredicate: state.isSendingSos
          ? (_) => false
          : defaultScrollNotificationPredicate,
      onRefresh: () async {
        context.read<PatientDashboardBloc>().add(
          const LoadPatientDashboardEvent(),
        );
        final authState = context.read<AuthBloc>().state;
        if (authState is AuthAuthenticated &&
            authState.user.role == 'patient') {
          unawaited(getIt<GetMedicinesUseCase>()(authState.user.id));
        }
      },
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            return TabScrollToTopListener(
              controller: _scrollController,
              builder: (context, scrollController) => SingleChildScrollView(
                controller: scrollController,
                physics: state.isSendingSos
                    ? const NeverScrollableScrollPhysics()
                    : const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    PatientDashboardHeader(
                      patientName: dashboard.patientName,
                      profilePhotoUrl: dashboard.profilePhotoUrl,
                    ),
                    const SizedBox(height: 20),
                    SlideToSosButton(
                      isSendingSos: state.isSendingSos,
                      onTriggered: () {
                        context.read<PatientDashboardBloc>().add(
                          const TriggerEmergencySosEvent(),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    PatientMedicationsSection(
                      todayMedicines: dashboard.todayMedicines,
                      isSendingSos: state.isSendingSos,
                    ),
                    const SizedBox(height: 20),
                    PatientLovedOnesSection(
                      lovedOnes: dashboard.lovedOnes,
                      constraints: constraints,
                      isSendingSos: state.isSendingSos,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
