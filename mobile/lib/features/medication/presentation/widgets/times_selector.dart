import 'package:material_ui/material_ui.dart';
import 'dosage_selector.dart';

class TimeDosageEntry {
  final TimeOfDay time;
  final String? customDosage;

  const TimeDosageEntry({
    required this.time,
    this.customDosage,
  });

  TimeDosageEntry copyWith({
    TimeOfDay? time,
    String? customDosage,
    bool clearCustomDosage = false,
  }) {
    return TimeDosageEntry(
      time: time ?? this.time,
      customDosage: clearCustomDosage ? null : (customDosage ?? this.customDosage),
    );
  }
}

class TimesSelector extends StatelessWidget {
  final List<TimeDosageEntry> entries;
  final String defaultDosage;
  final ValueChanged<List<TimeDosageEntry>> onChanged;

  const TimesSelector({
    super.key,
    required this.entries,
    required this.defaultDosage,
    required this.onChanged,
  });

  Future<void> _openDosageOverrideSheet(
    BuildContext context,
    int index,
  ) async {
    final entry = entries[index];
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return _DosageOverrideSheet(
          entry: entry,
          defaultDosage: defaultDosage,
          onApply: (newCustomDosage) {
            final updated = List<TimeDosageEntry>.from(entries);
            updated[index] = entry.copyWith(
              customDosage: newCustomDosage,
              clearCustomDosage: newCustomDosage == null,
            );
            onChanged(updated);
          },
        );
      },
    );
  }

  TimeOfDay _nextDefaultTime() {
    final existingKeys = entries
        .map((e) => '${e.time.hour}:${e.time.minute}')
        .toSet();
    const candidates = [
      TimeOfDay(hour: 8, minute: 0),
      TimeOfDay(hour: 14, minute: 0),
      TimeOfDay(hour: 20, minute: 0),
      TimeOfDay(hour: 22, minute: 0),
      TimeOfDay(hour: 12, minute: 0),
      TimeOfDay(hour: 18, minute: 0),
      TimeOfDay(hour: 10, minute: 0),
      TimeOfDay(hour: 16, minute: 0),
    ];
    for (final candidate in candidates) {
      if (!existingKeys.contains('${candidate.hour}:${candidate.minute}')) {
        return candidate;
      }
    }
    var hour = entries.isNotEmpty ? (entries.last.time.hour + 1) % 24 : 8;
    for (var i = 0; i < 24; i++) {
      final candidate = TimeOfDay(hour: hour, minute: 0);
      if (!existingKeys.contains('${candidate.hour}:${candidate.minute}')) {
        return candidate;
      }
      hour = (hour + 1) % 24;
    }
    return const TimeOfDay(hour: 8, minute: 0);
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...entries.asMap().entries.map((mapEntry) {
          final index = mapEntry.key;
          final entry = mapEntry.value;
          final isCustomized = entry.customDosage != null;
          final effectiveDosage = entry.customDosage ??
              (defaultDosage.trim().isNotEmpty
                  ? defaultDosage.trim()
                  : 'Dozaj seç');

          return Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(16),
                      color: Colors.white,
                    ),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: entry.time,
                            );
                            if (picked != null) {
                              final newList = List<TimeDosageEntry>.from(
                                entries,
                              );
                              newList[index] = entry.copyWith(time: picked);
                              onChanged(newList);
                            }
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.access_time,
                                  color: primaryColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  entry.time.format(context),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: () => _openDosageOverrideSheet(context, index),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isCustomized
                                  ? primaryColor.withValues(alpha: 0.12)
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isCustomized
                                    ? primaryColor
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  effectiveDosage,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isCustomized
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                    color: isCustomized
                                        ? primaryColor
                                        : Colors.black87,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.edit_outlined,
                                  size: 14,
                                  color: isCustomized
                                      ? primaryColor
                                      : Colors.black54,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (entries.length > 1) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(
                      Icons.remove_circle_outline,
                      color: Colors.red,
                    ),
                    onPressed: () {
                      final newList = List<TimeDosageEntry>.from(entries);
                      newList.removeAt(index);
                      onChanged(newList);
                    },
                  ),
                ],
              ],
            ),
          );
        }),
        if (entries.length < 12)
          TextButton.icon(
            onPressed: () {
              final newList = List<TimeDosageEntry>.from(entries);
              newList.add(TimeDosageEntry(time: _nextDefaultTime()));
              onChanged(newList);
            },
            icon: Icon(Icons.add, color: primaryColor),
            label: Text(
              'Saat Ekle',
              style: TextStyle(color: primaryColor),
            ),
          ),
      ],
    );
  }
}

class _DosageOverrideSheet extends StatefulWidget {
  final TimeDosageEntry entry;
  final String defaultDosage;
  final ValueChanged<String?> onApply;

  const _DosageOverrideSheet({
    required this.entry,
    required this.defaultDosage,
    required this.onApply,
  });

  @override
  State<_DosageOverrideSheet> createState() => _DosageOverrideSheetState();
}

class _DosageOverrideSheetState extends State<_DosageOverrideSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _customUnitController;
  late String _selectedUnit;
  late bool _isCustomUnit;

  @override
  void initState() {
    super.initState();
    final initial = (widget.entry.customDosage ?? widget.defaultDosage).trim();
    final parsed = DosageSelector.parse(initial);
    _amountController = TextEditingController(text: parsed.amount);
    _customUnitController = TextEditingController(
      text: parsed.isCustomUnit ? parsed.unit : '',
    );
    _selectedUnit = parsed.isCustomUnit
        ? DosageSelector.defaultUnit
        : parsed.unit;
    _isCustomUnit = parsed.isCustomUnit;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _customUnitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '${widget.entry.time.format(context)} Dozajı',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Bu saate özel farklı bir dozaj belirleyebilirsiniz.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 16),
            DosageSelector(
              amountController: _amountController,
              customUnitController: _customUnitController,
              selectedUnit: _selectedUnit,
              isCustomUnit: _isCustomUnit,
              onUnitChanged: (unit) {
                setState(() => _selectedUnit = unit);
              },
              onCustomUnitModeChanged: (custom) {
                setState(() => _isCustomUnit = custom);
              },
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (widget.entry.customDosage != null) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        widget.onApply(null);
                        Navigator.of(context).pop();
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Varsayılana Dön'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (!_formKey.currentState!.validate()) {
                        return;
                      }
                      final formatted = DosageSelector.format(
                        amount: _amountController.text,
                        unit: _isCustomUnit
                            ? _customUnitController.text
                            : _selectedUnit,
                      );
                      final matchesDefault =
                          formatted == widget.defaultDosage.trim();
                      widget.onApply(matchesDefault ? null : formatted);
                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Uygula',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
