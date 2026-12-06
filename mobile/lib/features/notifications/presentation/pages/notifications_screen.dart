import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection.dart';
import '../../../medication/domain/entities/medicine_log.dart';
import '../../../medication/domain/usecases/get_daily_logs_usecase.dart';
import '../../domain/entities/alert_entity.dart';
import '../../domain/usecases/mark_alert_as_read.dart';
import '../bloc/alert_bloc.dart';
import '../widgets/alert_list_tile.dart';

class NotificationsScreen extends StatelessWidget {
  final String patientId;
  final String? patientName;
  final bool isPrimaryAdmin;

  const NotificationsScreen({
    super.key,
    required this.patientId,
    this.patientName,
    this.isPrimaryAdmin = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<AlertBloc>()..add(LoadPatientAlerts(patientId)),
      child: _NotificationsView(
        patientId: patientId,
        patientName: patientName,
        isPrimaryAdmin: isPrimaryAdmin,
      ),
    );
  }
}

class _NotificationsView extends StatefulWidget {
  final String patientId;
  final String? patientName;
  final bool isPrimaryAdmin;

  const _NotificationsView({
    required this.patientId,
    this.patientName,
    this.isPrimaryAdmin = false,
  });

  @override
  State<_NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends State<_NotificationsView> {
  final ValueNotifier<String?> _openSwipeAlertId = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _openSwipeAlertId.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteAll(BuildContext context) async {
    final theme = Theme.of(context);
    final alertBloc = context.read<AlertBloc>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tüm Bildirimleri Sil'),
        content: const Text(
          'Tüm bildirimler listenizden silinecektir. Bu işlem yalnızca sizin görünümünüzü etkiler.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            child: const Text('Tümünü Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      _openSwipeAlertId.value = null;
      alertBloc.add(DeleteAllAlertsRequested(widget.patientId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasPatientName =
        widget.patientName != null && widget.patientName!.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Geri',
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bildirimler'),
            if (hasPatientName)
              Text(
                widget.patientName!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          BlocBuilder<AlertBloc, AlertState>(
            builder: (context, state) {
              if (state is AlertLoaded && state.alerts.isNotEmpty) {
                if (state.isDeletingAll) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                return IconButton(
                  icon: const Icon(Icons.delete_sweep_outlined),
                  tooltip: 'Tümünü sil',
                  onPressed: () => _confirmDeleteAll(context),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: BlocConsumer<AlertBloc, AlertState>(
        listener: (context, state) {
          if (state is AlertLoaded && state.actionError != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(state.actionError!),
                  backgroundColor: theme.colorScheme.error,
                ),
              );
          }
        },
        builder: (context, state) {
          if (state is AlertInitial || state is AlertLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is AlertError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 52,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.read<AlertBloc>().add(
                          LoadPatientAlerts(widget.patientId),
                        );
                      },
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Tekrar Dene'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is AlertLoaded) {
            return Stack(
              children: [
                RefreshIndicator(
                  onRefresh: () {
                    final completer = Completer<void>();
                    context.read<AlertBloc>().add(
                      RefreshPatientAlerts(
                        widget.patientId,
                        completer: completer,
                      ),
                    );
                    return completer.future;
                  },
                  child: state.alerts.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(24),
                          children: [
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.6,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.notifications_none_rounded,
                                      size: 56,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Henüz bildirim bulunmuyor',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Hastanızla ilgili yeni bir uyarı oluştuğunda burada listelenecektir.',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : NotificationListener<ScrollStartNotification>(
                          onNotification: (_) {
                            if (_openSwipeAlertId.value != null) {
                              _openSwipeAlertId.value = null;
                            }
                            return false;
                          },
                          child: ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: EdgeInsets.fromLTRB(
                              16,
                              16,
                              16,
                              state.unreadCount > 0 ? 76 : 16,
                            ),
                            itemCount: state.alerts.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final alert = state.alerts[index];
                              final isMarking = state.markingReadIds.contains(
                                alert.id,
                              );
                              return AlertListTile(
                                key: ValueKey(alert.id),
                                alert: alert,
                                isMarkingRead: isMarking,
                                openSwipeAlertId: _openSwipeAlertId,
                                onMarkAsRead: () {
                                  context.read<AlertBloc>().add(
                                    MarkAlertReadRequested(alert.id),
                                  );
                                },
                                onDelete: () {
                                  context.read<AlertBloc>().add(
                                    DeleteAlertRequested(alert.id),
                                  );
                                },
                                onTap: () => _handleAlertTap(context, alert),
                              );
                            },
                          ),
                        ),
                ),
                if (state.unreadCount > 0)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SafeArea(
                      top: false,
                      child: Center(
                        child: ElevatedButton.icon(
                          onPressed: state.isMarkingAllRead
                              ? null
                              : () => context.read<AlertBloc>().add(
                                  MarkAllAlertsReadRequested(widget.patientId),
                                ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            elevation: 4,
                            minimumSize: const Size(0, 46),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            shape: const StadiumBorder(),
                          ),
                          icon: state.isMarkingAllRead
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: theme.colorScheme.onPrimary,
                                  ),
                                )
                              : const Icon(Icons.done_all_rounded, size: 20),
                          label: const Text('Tümünü Okundu İşaretle'),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Future<void> _handleAlertTap(BuildContext context, AlertEntity alert) async {
    final targetPatientId = alert.patientId.isNotEmpty
        ? alert.patientId
        : widget.patientId;

    if (alert.isSafeZoneAlert || alert.isEmergencyAlert) {
      if (!alert.isRead) {
        unawaited(getIt<MarkAlertAsRead>()(alert.id));
      }
      context.goNamed(
        'caregiver_map',
        queryParameters: {'patientId': targetPatientId},
      );
    } else if (alert.isMedicationAlert) {
      final sentLocal = alert.sentAt.toLocal();
      final dateParam =
          '${sentLocal.year}-${sentLocal.month.toString().padLeft(2, '0')}-${sentLocal.day.toString().padLeft(2, '0')}';

      final refId = alert.referenceId;
      if (refId != null && refId.isNotEmpty) {
        if (!alert.isRead) {
          context.read<AlertBloc>().add(MarkAlertReadRequested(alert.id));
        }
        context.pushNamed(
          'notification_medication_detail',
          pathParameters: {'id': refId},
          queryParameters: {
            'patientId': targetPatientId,
            'isPrimaryAdmin': widget.isPrimaryAdmin.toString(),
            'date': dateParam,
          },
        );
        return;
      }

      final matchedLog = await _resolveMedicationLog(targetPatientId, alert);
      if (!context.mounted) return;

      if (matchedLog != null) {
        if (!alert.isRead) {
          context.read<AlertBloc>().add(MarkAlertReadRequested(alert.id));
        }
        context.pushNamed(
          'notification_medication_detail',
          pathParameters: {'id': matchedLog.id},
          queryParameters: {
            'patientId': targetPatientId,
            'isPrimaryAdmin': widget.isPrimaryAdmin.toString(),
            'date': dateParam,
          },
          extra: matchedLog,
        );
      } else {
        if (!alert.isRead) {
          unawaited(getIt<MarkAlertAsRead>()(alert.id));
        }
        context.goNamed(
          'caregiver_medications',
          queryParameters: {'date': dateParam},
        );
      }
    } else if (!alert.isRead) {
      context.read<AlertBloc>().add(MarkAlertReadRequested(alert.id));
    }
  }

  Future<MedicineLog?> _resolveMedicationLog(
    String targetPatientId,
    AlertEntity alert,
  ) async {
    if (targetPatientId.isEmpty) return null;

    final result = await getIt<GetDailyLogsUseCase>()(
      targetPatientId,
      alert.sentAt,
    );

    return result.fold((_) => null, (logs) {
      if (logs.isEmpty) return null;

      final lowerMessage = alert.message.toLowerCase();
      final timeMatch = RegExp(r'\b(\d{2}:\d{2})\b').firstMatch(alert.message);
      final targetTime = timeMatch?.group(1);

      bool matchesName(MedicineLog log) =>
          log.medicineName.isNotEmpty &&
          lowerMessage.contains(log.medicineName.toLowerCase());

      bool matchesTime(MedicineLog log) {
        if (targetTime == null) return false;
        final local = log.scheduledAt.toLocal();
        final localFormatted =
            '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
        final rawFormatted =
            '${log.scheduledAt.hour.toString().padLeft(2, '0')}:${log.scheduledAt.minute.toString().padLeft(2, '0')}';
        return localFormatted == targetTime || rawFormatted == targetTime;
      }

      for (final log in logs) {
        if (matchesName(log) && matchesTime(log)) return log;
      }
      for (final log in logs) {
        if (matchesName(log)) return log;
      }
      if (targetTime != null) {
        for (final log in logs) {
          if (matchesTime(log) && log.status == 2) return log;
        }
        for (final log in logs) {
          if (matchesTime(log)) return log;
        }
      }
      return null;
    });
  }
}
