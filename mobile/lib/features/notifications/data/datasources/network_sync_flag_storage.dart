import 'package:shared_preferences/shared_preferences.dart';

class NetworkSyncFlagStorage {
  static const String _pendingKey = 'pending_network_refresh';
  static const String _patientIdsKey = 'pending_network_refresh_patient_ids';

  const NetworkSyncFlagStorage._();

  static Future<void> markPending({String? patientId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    await prefs.setBool(_pendingKey, true);

    final trimmedId = patientId?.trim();
    if (trimmedId != null && trimmedId.isNotEmpty) {
      final existing = List<String>.from(
        prefs.getStringList(_patientIdsKey) ?? const [],
      );
      if (!existing.contains(trimmedId)) {
        existing.add(trimmedId);
        await prefs.setStringList(_patientIdsKey, existing);
      }
    }
  }

  static Future<({bool hasPending, List<String> patientIds})>
  consumePending() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final hasPending = prefs.getBool(_pendingKey) ?? false;
    final patientIds = List<String>.from(
      prefs.getStringList(_patientIdsKey) ?? const [],
    );

    if (hasPending || patientIds.isNotEmpty) {
      await prefs.remove(_pendingKey);
      await prefs.remove(_patientIdsKey);
    }

    return (hasPending: hasPending, patientIds: patientIds);
  }
}
