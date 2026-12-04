import 'package:equatable/equatable.dart';

class MedicineSchedule extends Equatable {
  final String time; // "HH:mm:ss", TR local time
  final String dosage;

  const MedicineSchedule({
    required this.time,
    required this.dosage,
  });

  @override
  List<Object?> get props => [time, dosage];
}

class Medicine extends Equatable {
  final String id;
  final String patientId;
  final String name;
  final String dosage;
  final String? instructions;
  final List<String> scheduleTimes; // "HH:mm:ss", TR local time
  final List<MedicineSchedule> schedules;
  final List<int> daysOfWeek; // 1 = Monday, 7 = Sunday
  final DateTime startDate;
  final DateTime? endDate;
  final bool isActive;

  const Medicine({
    required this.id,
    required this.patientId,
    required this.name,
    required this.dosage,
    this.instructions,
    required this.scheduleTimes,
    this.schedules = const [],
    required this.daysOfWeek,
    required this.startDate,
    this.endDate,
    required this.isActive,
  });

  static String _hhmmKey(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length >= 5 && trimmed.contains(':')) {
      return trimmed.substring(0, 5);
    }
    return trimmed;
  }

  String dosageForTime(String time) {
    final normalized = time.trim();
    final shortKey = _hhmmKey(normalized);
    for (final schedule in schedules) {
      final scheduleTime = schedule.time.trim();
      if ((scheduleTime == normalized || _hhmmKey(scheduleTime) == shortKey) &&
          schedule.dosage.trim().isNotEmpty) {
        return schedule.dosage.trim();
      }
    }
    return dosage;
  }

  List<String> get effectiveScheduleTimes => schedules.isNotEmpty
      ? schedules.map((s) => s.time).toList()
      : scheduleTimes;

  List<MedicineSchedule> get effectiveSchedules {
    final defaultDose = dosage.trim();
    if (schedules.isNotEmpty) {
      final list = schedules
          .map(
            (s) => MedicineSchedule(
              time: s.time.trim(),
              dosage: s.dosage.trim().isNotEmpty
                  ? s.dosage.trim()
                  : defaultDose,
            ),
          )
          .toList();
      list.sort((a, b) => a.time.compareTo(b.time));
      return list;
    }
    final times = scheduleTimes.map((t) => t.trim()).where((t) => t.isNotEmpty).toList()
      ..sort();
    return times
        .map((t) => MedicineSchedule(time: t, dosage: defaultDose))
        .toList();
  }

  bool get hasVariedDosages {
    final slots = effectiveSchedules;
    final distinctDosages = slots
        .map((s) => s.dosage.trim())
        .where((d) => d.isNotEmpty)
        .toSet();
    if (distinctDosages.length > 1) return true;
    final defaultDose = dosage.trim();
    if (distinctDosages.length == 1 &&
        defaultDose.isNotEmpty &&
        distinctDosages.first != defaultDose) {
      return true;
    }
    return false;
  }

  String get dosageSummary {
    final slots = effectiveSchedules;
    if (!hasVariedDosages) {
      final defaultDose = dosage.trim();
      if (defaultDose.isNotEmpty) return defaultDose;
      return slots.isNotEmpty ? slots.first.dosage.trim() : '';
    }
    return slots
        .map((s) {
          final hhmm = s.time.length >= 5 ? s.time.substring(0, 5) : s.time;
          final dose = s.dosage.trim().isNotEmpty ? s.dosage.trim() : dosage.trim();
          return dose.isNotEmpty ? '$hhmm $dose' : hhmm;
        })
        .join(' · ');
  }

  Medicine copyWith({
    String? id,
    String? patientId,
    String? name,
    String? dosage,
    String? instructions,
    bool clearInstructions = false,
    List<String>? scheduleTimes,
    List<MedicineSchedule>? schedules,
    List<int>? daysOfWeek,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    bool? isActive,
  }) {
    return Medicine(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      instructions: clearInstructions
          ? null
          : (instructions ?? this.instructions),
      scheduleTimes: scheduleTimes ?? this.scheduleTimes,
      schedules: schedules ?? this.schedules,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [
    id,
    patientId,
    name,
    dosage,
    instructions,
    scheduleTimes,
    schedules,
    daysOfWeek,
    startDate,
    endDate,
    isActive,
  ];
}
