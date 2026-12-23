import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/di/injection.dart';
import 'package:mobile/core/services/app_audio_player_service.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:mobile/features/medication/domain/usecases/get_medicines_usecase.dart';
import 'package:mobile/features/medication/presentation/bloc/medicine_bloc.dart';
import 'package:mobile/features/medication/presentation/bloc/medicine_event.dart';
import 'package:mobile/features/notifications/data/datasources/network_sync_flag_storage.dart';
import 'package:mobile/features/notifications/domain/entities/notification_payload.dart';
import 'package:mobile/features/notifications/service/notification_service.dart';
import 'package:mobile/features/patient/presentation/bloc/patient_dashboard_bloc.dart';
import '../../../../core/widgets/app_bottom_nav_bar.dart';
import '../../../../core/widgets/tab_scroll_to_top_scope.dart';

class PatientLayout extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const PatientLayout({super.key, required this.navigationShell});

  @override
  State<PatientLayout> createState() => _PatientLayoutState();
}

class _PatientLayoutState extends State<PatientLayout>
    with WidgetsBindingObserver {
  /// Bildirim tıklama olaylarını dinleyen abonelik.
  StreamSubscription<NotificationPayload>? _tapSubscription;

  /// Bakım ekibi değişiklik bildirimlerini dinleyen abonelik.
  StreamSubscription<NotificationPayload>? _careTeamSubscription;

  /// Son ilaç alarmı senkronizasyonunun yapıldığı zaman (30 sn throttle için).
  DateTime? _lastMedicationSyncAt;

  /// Aynı sekmeye tekrar dokunulduğunda liste başa kaydırmasını tetikleyen bildirimci.
  final TabScrollToTopNotifier _tabScrollNotifier = TabScrollToTopNotifier();

  /// Yaşam döngüsü gözlemcisini ve bildirim dinleyicilerini kurar; uygulama
  /// açılışında yerel ilaç alarmlarını zorla senkronize eder.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final notificationService = getIt<NotificationService>();
    _tapSubscription = notificationService.onNotificationTap.listen(
      _handleNotificationTap,
    );
    _careTeamSubscription = notificationService.onCareTeamEvent.listen(
      _handleCareTeamEvent,
    );
    // İlk açılışta hastanın güncel ilaç listesini çekip yerel alarmları hizala.
    _syncMedicationAlarms(force: true);
  }

  @override
  void didUpdateWidget(covariant PatientLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIndex = oldWidget.navigationShell.currentIndex;
    final newIndex = widget.navigationShell.currentIndex;
    if (oldIndex != newIndex) {
      // IndexedStack sekme değişiminde çalan ses kaydının diğer sekmelerde
      // devam etmemesi için anında duraklat.
      unawaited(getIt<AppAudioPlayerService>().pause());
    }
  }

  @override
  void dispose() {
    _tapSubscription?.cancel();
    _careTeamSubscription?.cancel();
    _tabScrollNotifier.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Uygulama ön plana döndüğünde ilaç alarmlarını (30 sn throttle ile) ve
  /// arka planda gelen bakım ekibi güncelleme bayrağını kontrol eder.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncMedicationAlarms();
      unawaited(_consumeBackgroundNetworkSync());
    }
  }

  /// Ön planda gelen `NETWORK_UPDATED` olayında hasta dashboard'unu sessizce yeniler.
  void _handleCareTeamEvent(NotificationPayload payload) {
    if (!mounted) return;
    if (payload.actionType == NotificationActionType.networkUpdated) {
      context.read<PatientDashboardBloc>().add(
        const LoadPatientDashboardEvent(silent: true),
      );
    }
  }

  /// Arka plandayken diske yazılan bakım ekibi yenileme bayrağını tüketir ve
  /// gerekiyorsa dashboard verisini sessizce günceller.
  Future<void> _consumeBackgroundNetworkSync() async {
    final pending = await NetworkSyncFlagStorage.consumePending();
    if (!mounted || !pending.hasPending) return;
    context.read<PatientDashboardBloc>().add(
      const LoadPatientDashboardEvent(silent: true),
    );
  }

  /// Hasta cihazında ilaç listesini backend'den çekerek yerel alarmların
  /// yeniden senkronize edilmesini tetikler.
  ///
  /// [force] değeri `false` ise gereksiz ağ çağrılarını önlemek için son
  /// senkronizasyondan itibaren 30 saniyelik throttle uygulanır.
  void _syncMedicationAlarms({bool force = false}) {
    if (!force &&
        _lastMedicationSyncAt != null &&
        DateTime.now().difference(_lastMedicationSyncAt!) <
            const Duration(seconds: 30)) {
      return;
    }

    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated && authState.user.role == 'patient') {
      _lastMedicationSyncAt = DateTime.now();
      // `MedicineRepositoryImpl.getMedicines` yanıt geldiğinde yerel alarmları otomatik senkronize eder.
      unawaited(getIt<GetMedicinesUseCase>()(authState.user.id));
    }
  }

  /// İlaç hatırlatıcı bildirimine tıklandığında günlük ilaç ekranı verisini tazeler.
  void _handleNotificationTap(NotificationPayload payload) {
    if (!mounted) return;
    if (payload.actionType == NotificationActionType.medicationReminder) {
      final authState = context.read<AuthBloc>().state;
      if (authState is AuthAuthenticated) {
        context.read<MedicineBloc>().add(
          LoadDailyMedicinesEvent(
            authState.user.id,
            DateTime.now(),
            loadMedicinesList: true,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoggingOut = context.select<AuthBloc, bool>(
      (bloc) =>
          bloc.state is AuthAuthenticated &&
          (bloc.state as AuthAuthenticated).isLoggingOut,
    );
    final isSendingSos = context.select<PatientDashboardBloc, bool>(
      (bloc) =>
          bloc.state is PatientDashboardLoaded &&
          (bloc.state as PatientDashboardLoaded).isSendingSos,
    );
    final isNavEnabled = !isLoggingOut && !isSendingSos;

    return Scaffold(
      body: TabScrollToTopScope(
        notifier: _tabScrollNotifier,
        child: widget.navigationShell,
      ), // go_router arka planda IndexedStack'i kendi yönetir
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: widget.navigationShell.currentIndex,
        isEnabled: isNavEnabled,
        items: const [
          AppNavItem(icon: Icons.home_rounded, label: 'Ana Sayfa'),
          AppNavItem(icon: Icons.medication_rounded, label: 'İlaçlarım'),
          AppNavItem(icon: Icons.photo_album_rounded, label: 'Anılarım'),
          AppNavItem(icon: Icons.person, label: 'Profil'),
        ],
        onTap: (index) {
          if (!isNavEnabled) return;
          // Path'leri bilmemize gerek yok, go_router index'e göre Branch'e (dallanmaya) gider.
          // initialLocation parametresi ile o sekmeye tıklandığında sekmenin ilk haline sıfırlanmasını tetikleriz.
          final wasAlreadyOnTab = index == widget.navigationShell.currentIndex;
          widget.navigationShell.goBranch(
            index,
            initialLocation: wasAlreadyOnTab,
          );
          if (wasAlreadyOnTab && ModalRoute.of(context)?.isCurrent == true) {
            _tabScrollNotifier.notifyTabReselected();
          }
          if (index == 1 && !wasAlreadyOnTab) {
            final authState = context.read<AuthBloc>().state;
            if (authState is AuthAuthenticated) {
              final patientId = authState.user.id;
              context.read<MedicineBloc>().add(
                LoadDailyMedicinesEvent(
                  patientId,
                  DateTime.now(),
                  loadMedicinesList: true,
                ),
              );
            }
          }
        },
      ),
    );
  }
}
