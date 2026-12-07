import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/widgets/app_snack_bar.dart';
import '../../domain/entities/medicine.dart';
import '../bloc/medicine_bloc.dart';
import '../bloc/medicine_event.dart';
import '../bloc/medicine_state.dart';
import '../widgets/dosage_selector.dart';
import '../widgets/medicine_form_body.dart';
import '../widgets/times_selector.dart';

class MedicineFormScreen extends StatefulWidget {
  final String? medicationId;
  final String? patientId;

  const MedicineFormScreen({
    super.key,
    this.medicationId,
    this.patientId,
  });

  @override
  State<MedicineFormScreen> createState() => _MedicineFormScreenState();
}

class _MedicineFormScreenState extends State<MedicineFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _dosageAmountController;
  late TextEditingController _customUnitController;
  late TextEditingController _instructionsController;

  String _selectedDosageUnit = DosageSelector.defaultUnit;
  bool _isCustomDosageUnit = false;
  List<TimeDosageEntry> _timeEntries = [
    const TimeDosageEntry(time: TimeOfDay(hour: 8, minute: 0)),
  ];
  List<int> _selectedDays = [1, 2, 3, 4, 5, 6, 7];
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  Medicine? _existingMedication;

  String get _currentDefaultDosage => DosageSelector.format(
    amount: _dosageAmountController.text,
    unit: _isCustomDosageUnit
        ? _customUnitController.text
        : _selectedDosageUnit,
  );

  void _onDosageTextChanged() {
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _dosageAmountController = TextEditingController()
      ..addListener(_onDosageTextChanged);
    _customUnitController = TextEditingController()
      ..addListener(_onDosageTextChanged);
    _instructionsController = TextEditingController();

    if (widget.medicationId != null && widget.medicationId!.isNotEmpty) {
      context.read<MedicineBloc>().add(
        LoadMedicineDetailsEvent(medicineId: widget.medicationId!),
      );
    }
  }

  void _applyDefaultDosage(String dosage) {
    final parsedDosage = DosageSelector.parse(dosage);
    _dosageAmountController.text = parsedDosage.amount;
    _isCustomDosageUnit = parsedDosage.isCustomUnit;
    if (parsedDosage.isCustomUnit) {
      _selectedDosageUnit = DosageSelector.defaultUnit;
      _customUnitController.text = parsedDosage.unit;
    } else {
      _selectedDosageUnit = parsedDosage.unit;
      _customUnitController.clear();
    }
  }

  void _populateFromMedicine(Medicine medicine) {
    _existingMedication = medicine;
    _nameController.text = medicine.name;
    _applyDefaultDosage(medicine.dosage);
    _instructionsController.text = medicine.instructions ?? '';
    _selectedDays = List<int>.from(medicine.daysOfWeek);
    _startDate = medicine.startDate;
    _endDate = medicine.endDate;

    final parsedEntries = <TimeDosageEntry>[];
    final defaultDose = medicine.dosage.trim();

    void addTimeEntry(String rawTime, String? slotDosage) {
      final parts = rawTime.trim().split(':');
      if (parts.length < 2) return;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null ||
          minute == null ||
          hour < 0 ||
          hour > 23 ||
          minute < 0 ||
          minute > 59) {
        return;
      }
      final trimmedSlot = slotDosage?.trim() ?? '';
      final isDifferent = trimmedSlot.isNotEmpty && trimmedSlot != defaultDose;
      parsedEntries.add(
        TimeDosageEntry(
          time: TimeOfDay(hour: hour, minute: minute),
          customDosage: isDifferent ? trimmedSlot : null,
        ),
      );
    }

    if (medicine.schedules.isNotEmpty) {
      for (final schedule in medicine.schedules) {
        addTimeEntry(schedule.time, schedule.dosage);
      }
    } else {
      for (final rawTime in medicine.scheduleTimes) {
        addTimeEntry(rawTime, null);
      }
    }

    _timeEntries = parsedEntries.isNotEmpty
        ? parsedEntries
        : [const TimeDosageEntry(time: TimeOfDay(hour: 8, minute: 0))];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dosageAmountController
      ..removeListener(_onDosageTextChanged)
      ..dispose();
    _customUnitController
      ..removeListener(_onDosageTextChanged)
      ..dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  String _toApiTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}:00';

  void _saveForm() {
    if (_formKey.currentState!.validate()) {
      if (_selectedDays.isEmpty) {
        AppSnackBar.showError(context, 'Lütfen en az bir gün seçin');
        return;
      }

      if (_timeEntries.isEmpty) {
        AppSnackBar.showError(context, 'Lütfen en az bir saat ekleyin');
        return;
      }

      if (_timeEntries.length > 12) {
        AppSnackBar.showError(context, 'Günde en fazla 12 saat eklenebilir');
        return;
      }

      if (_endDate != null) {
        final startOnly = DateTime(
          _startDate.year,
          _startDate.month,
          _startDate.day,
        );
        final endOnly = DateTime(
          _endDate!.year,
          _endDate!.month,
          _endDate!.day,
        );
        if (endOnly.isBefore(startOnly)) {
          AppSnackBar.showError(
            context,
            'Bitiş tarihi başlangıç tarihinden önce olamaz',
          );
          return;
        }
      }

      final trimmedName = _nameController.text.trim();
      final trimmedDosage = _currentDefaultDosage;
      final Map<String, TimeDosageEntry> uniqueByTime = {};
      for (final entry in _timeEntries) {
        final apiTime = _toApiTime(entry.time);
        if (uniqueByTime.containsKey(apiTime)) {
          AppSnackBar.showError(
            context,
            'Aynı saat birden fazla kez eklenemez. Lütfen saatleri kontrol edin.',
          );
          return;
        }
        uniqueByTime[apiTime] = entry;
      }
      final formattedTimes = uniqueByTime.keys.toList()..sort();
      final schedules = formattedTimes.map((timeKey) {
        final custom = uniqueByTime[timeKey]?.customDosage?.trim();
        final effective = (custom != null && custom.isNotEmpty)
            ? custom
            : trimmedDosage;
        return MedicineSchedule(time: timeKey, dosage: effective);
      }).toList();
      final rawInstructions = _instructionsController.text.trim();
      final String? trimmedInstructions = rawInstructions.isEmpty
          ? null
          : rawInstructions;

      if (_existingMedication != null) {
        final updated = _existingMedication!.copyWith(
          name: trimmedName,
          dosage: trimmedDosage,
          instructions: trimmedInstructions,
          clearInstructions: trimmedInstructions == null,
          scheduleTimes: formattedTimes,
          schedules: schedules,
          daysOfWeek: _selectedDays,
          startDate: _startDate,
          endDate: _endDate,
          clearEndDate: _endDate == null,
        );
        context.read<MedicineBloc>().add(UpdateMedicineEvent(updated));
      } else {
        final newMed = Medicine(
          id: '',
          patientId: widget.patientId ?? '',
          name: trimmedName,
          dosage: trimmedDosage,
          instructions: trimmedInstructions,
          scheduleTimes: formattedTimes,
          schedules: schedules,
          daysOfWeek: _selectedDays,
          startDate: _startDate,
          endDate: _endDate,
          isActive: true,
        );
        context.read<MedicineBloc>().add(AddMedicineEvent(newMed));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.medicationId != null;

    return BlocConsumer<MedicineBloc, MedicineState>(
      listener: (context, state) {
        if (state is MedicineDetailsLoaded) {
          setState(() {
            _populateFromMedicine(state.medicine);
          });
        } else if (state is MedicineError) {
          AppSnackBar.showError(context, state.message);
        } else if (state is MedicineOperationSuccess) {
          if (context.mounted && context.canPop()) {
            context.pop(true);
          }
        }
      },
      builder: (context, state) {
        final isLoadingDetails =
            isEditing &&
            _existingMedication == null &&
            state is MedicineLoading;
        final isSaving = state is MedicineLoading && !isLoadingDetails;

        return Scaffold(
          appBar: AppBar(
            title: Text(isEditing ? 'İlacı Düzenle' : 'Yeni İlaç Ekle'),
            elevation: 0,
          ),
          body: SafeArea(
            child: isLoadingDetails
                ? const Center(child: CircularProgressIndicator())
                : MedicineFormBody(
                    formKey: _formKey,
                    nameController: _nameController,
                    dosageAmountController: _dosageAmountController,
                    customUnitController: _customUnitController,
                    instructionsController: _instructionsController,
                    selectedDosageUnit: _selectedDosageUnit,
                    isCustomDosageUnit: _isCustomDosageUnit,
                    selectedDays: _selectedDays,
                    startDate: _startDate,
                    endDate: _endDate,
                    timeEntries: _timeEntries,
                    currentDefaultDosage: _currentDefaultDosage,
                    isEditing: isEditing,
                    isSaving: isSaving,
                    onUnitChanged: (unit) {
                      setState(() {
                        _selectedDosageUnit = unit;
                      });
                    },
                    onCustomUnitModeChanged: (isCustom) {
                      setState(() {
                        _isCustomDosageUnit = isCustom;
                      });
                    },
                    onDaysChanged: (days) {
                      setState(() {
                        _selectedDays = days;
                      });
                    },
                    onStartDateChanged: (date) {
                      setState(() {
                        _startDate = date;
                      });
                    },
                    onEndDateChanged: (date) {
                      setState(() {
                        _endDate = date;
                      });
                    },
                    onTimeEntriesChanged: (entries) {
                      if (entries.length == 1 &&
                          entries.first.customDosage != null) {
                        _applyDefaultDosage(entries.first.customDosage!);
                        setState(() {
                          _timeEntries = [
                            entries.first.copyWith(clearCustomDosage: true),
                          ];
                        });
                      } else {
                        setState(() {
                          _timeEntries = entries;
                        });
                      }
                    },
                    onSave: _saveForm,
                  ),
          ),
        );
      },
    );
  }
}
