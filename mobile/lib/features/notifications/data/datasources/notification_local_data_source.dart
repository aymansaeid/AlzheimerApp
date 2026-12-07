import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../../medication/domain/entities/medicine.dart';
import '../../domain/utils/medication_alarm_calculator.dart';

enum LocalNotificationChannel {
  general,
  emergencySos,
  safeZone,
  statusUpdate,
  medication,
  careTeam,
}

abstract class NotificationLocalDataSource {
  Future<void> init();
  Stream<String> get onNotificationTap;
  Future<String?> getInitialNotificationPayload();
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    LocalNotificationChannel channel = LocalNotificationChannel.general,
  });
  Future<void> syncMedicationReminders(List<Medicine> medications);
  Future<void> cancelMedicationReminders(String medicineId);
  Future<void> cancelAllMedicationReminders();
  Future<void> cancelAllNotifications();
}

@LazySingleton(as: NotificationLocalDataSource)
class NotificationLocalDataSourceImpl implements NotificationLocalDataSource {
  final FlutterLocalNotificationsPlugin _localPlugin =
      FlutterLocalNotificationsPlugin();

  final StreamController<String> _tapController =
      StreamController<String>.broadcast();
  bool _isInitialized = false;

  static const String _medType = 'MED_REMINDER';

  static const _generalChannel = AndroidNotificationChannel(
    'alzcare_high_priority_channel',
    'Önemli Bildirimler',
    description: 'Uygulama genelindeki yüksek öncelikli bildirimler.',
    importance: Importance.max,
    enableVibration: true,
    playSound: true,
  );

  static final _emergencySosChannel = AndroidNotificationChannel(
    'emergency_sos_channel',
    'Acil Durum (SOS)',
    description: 'Hasta acil yardım butonuna bastığında anlık yüksek öncelikli alarm.',
    importance: Importance.max,
    enableVibration: true,
    vibrationPattern: Int64List.fromList([0, 500, 250, 500, 250, 500]),
    playSound: true,
  );

  static const _safeZoneChannel = AndroidNotificationChannel(
    'safezone_alerts_channel',
    'Güvenli Bölge Bildirimleri',
    description: 'Hasta güvenli bölge dışına çıktığında acil uyarı verir.',
    importance: Importance.max,
  );

  static const _statusUpdateChannel = AndroidNotificationChannel(
    'status_updates_channel',
    'Durum Güncellemeleri',
    description:
        'Hasta güvenli bölgeye döndüğünde veya konum tekrar alındığında bilgilendirme.',
    importance: Importance.defaultImportance,
    enableVibration: true,
    playSound: true,
  );

  static const _medicationChannel = AndroidNotificationChannel(
    'medication_reminders_channel',
    'İlaç Hatırlatıcıları',
    description:
        'Zamanı gelen ilaçlar için sesli ve yüksek öncelikli alarmlar.',
    importance: Importance.max,
  );

  static const _careTeamChannel = AndroidNotificationChannel(
    'care_team_channel',
    'Bakım Ekibi Bildirimleri',
    description: 'Bakım ekibi üyelik ve yönetici yetkisi değişiklikleri.',
    importance: Importance.high,
  );

  @override
  Stream<String> get onNotificationTap => _tapController.stream;

  @override
  Future<void> init() async {
    if (_isInitialized) return;
    _isInitialized = true;

    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_launcher_foreground'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _localPlugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (res) {
        final payload = res.payload;
        if (payload != null && payload.isNotEmpty) {
          _tapController.add(payload);
        }
      },
    );

    final androidPlugin = _localPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(_generalChannel);
    await androidPlugin?.createNotificationChannel(_emergencySosChannel);
    await androidPlugin?.createNotificationChannel(_safeZoneChannel);
    await androidPlugin?.createNotificationChannel(_statusUpdateChannel);
    await androidPlugin?.createNotificationChannel(_medicationChannel);
    await androidPlugin?.createNotificationChannel(_careTeamChannel);
  }

  @override
  Future<String?> getInitialNotificationPayload() async {
    try {
      final details = await _localPlugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp == true) {
        final payload = details?.notificationResponse?.payload;
        if (payload != null && payload.isNotEmpty) {
          return payload;
        }
      }
    } catch (e) {
      debugPrint('getInitialNotificationPayload error: $e');
    }
    return null;
  }

  @override
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    LocalNotificationChannel channel = LocalNotificationChannel.general,
  }) async {
    final AndroidNotificationChannel androidChannel = switch (channel) {
      LocalNotificationChannel.emergencySos => _emergencySosChannel,
      LocalNotificationChannel.safeZone => _safeZoneChannel,
      LocalNotificationChannel.statusUpdate => _statusUpdateChannel,
      LocalNotificationChannel.medication => _medicationChannel,
      LocalNotificationChannel.careTeam => _careTeamChannel,
      LocalNotificationChannel.general => _generalChannel,
    };

    final Priority androidPriority = switch (channel) {
      LocalNotificationChannel.emergencySos => Priority.max,
      LocalNotificationChannel.statusUpdate => Priority.defaultPriority,
      _ => Priority.high,
    };

    final AndroidNotificationCategory? androidCategory =
        channel == LocalNotificationChannel.emergencySos
            ? AndroidNotificationCategory.alarm
            : null;

    final InterruptionLevel iosInterruptionLevel = switch (channel) {
      LocalNotificationChannel.emergencySos ||
      LocalNotificationChannel.safeZone ||
      LocalNotificationChannel.medication => InterruptionLevel.timeSensitive,
      LocalNotificationChannel.statusUpdate ||
      LocalNotificationChannel.careTeam ||
      LocalNotificationChannel.general => InterruptionLevel.active,
    };

    await _localPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          androidChannel.id,
          androidChannel.name,
          channelDescription: androidChannel.description,
          importance: androidChannel.importance,
          priority: androidPriority,
          category: androidCategory,
          vibrationPattern: androidChannel.vibrationPattern,
          enableVibration: androidChannel.enableVibration,
          playSound: androidChannel.playSound,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          presentBanner: true,
          presentList: true,
          interruptionLevel: iosInterruptionLevel,
        ),
      ),
      payload: payload,
    );
  }

  @override
  Future<void> syncMedicationReminders(List<Medicine> medications) async {
    try {
      final pending = await _localPlugin.pendingNotificationRequests();
      final existingMap = <int, PendingNotificationRequest>{
        for (final req in pending)
          if (_isMedicationPayload(req.payload)) req.id: req,
      };

      final now = tz.TZDateTime.now(tz.local);
      final plannedAlarms = calculateMedicationAlarms(
        medications: medications,
        now: now,
        location: tz.local,
      );
      final expectedIds = <int>{};

      for (final alarm in plannedAlarms) {
        expectedIds.add(alarm.id);

        final existing = existingMap[alarm.id];
        final isUnchanged =
            existing != null &&
            existing.title == alarm.title &&
            existing.body == alarm.body &&
            existing.payload == alarm.payloadJson;

        if (!isUnchanged) {
          if (existing != null) await _localPlugin.cancel(id: alarm.id);
          await _scheduleAlarm(alarm);
        }
      }

      // Güncel listede olmayan eski bildirimleri sil
      for (final existingId in existingMap.keys) {
        if (!expectedIds.contains(existingId)) {
          await _localPlugin.cancel(id: existingId);
        }
      }
    } catch (e) {
      debugPrint('İlaç senkronizasyon hatası: $e');
    }
  }

  @override
  Future<void> cancelMedicationReminders(String medicineId) async {
    final pending = await _localPlugin.pendingNotificationRequests();
    for (final req in pending) {
      if (_isMedicationPayload(req.payload, targetMedicineId: medicineId)) {
        await _localPlugin.cancel(id: req.id);
      }
    }
  }

  @override
  Future<void> cancelAllMedicationReminders() async {
    try {
      final pending = await _localPlugin.pendingNotificationRequests();
      for (final req in pending) {
        if (_isMedicationPayload(req.payload)) {
          await _localPlugin.cancel(id: req.id);
        }
      }
    } catch (e) {
      debugPrint('cancelAllMedicationReminders error: $e');
    }
  }

  @override
  Future<void> cancelAllNotifications() async {
    try {
      await _localPlugin.cancelAll();
    } catch (e) {
      debugPrint('cancelAllNotifications error: $e');
    }
  }

  Future<void> _scheduleAlarm(PlannedMedicationAlarm alarm) async {
    final DateTimeComponents? matchComponents = switch (alarm.repeatMode) {
      MedicationAlarmRepeatMode.none => null,
      MedicationAlarmRepeatMode.daily => DateTimeComponents.time,
      MedicationAlarmRepeatMode.weekly => DateTimeComponents.dayOfWeekAndTime,
    };

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _medicationChannel.id,
        _medicationChannel.name,
        channelDescription: _medicationChannel.description,
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        presentBanner: true,
        presentList: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      ),
    );

    try {
      await _localPlugin.zonedSchedule(
        id: alarm.id,
        title: alarm.title,
        body: alarm.body,
        scheduledDate: alarm.scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: matchComponents,
        payload: alarm.payloadJson,
      );
    } on PlatformException catch (e) {
      debugPrint(
        'Exact alarm scheduling failed ($e), falling back to inexact.',
      );
      await _localPlugin.zonedSchedule(
        id: alarm.id,
        title: alarm.title,
        body: alarm.body,
        scheduledDate: alarm.scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: matchComponents,
        payload: alarm.payloadJson,
      );
    }
  }

  bool _isMedicationPayload(String? payload, {String? targetMedicineId}) {
    if (payload == null) return false;
    try {
      final map = jsonDecode(payload) as Map<String, dynamic>;
      if (map['type'] != _medType) return false;
      if (targetMedicineId != null && map['medicineId'] != targetMedicineId) {
        return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}
