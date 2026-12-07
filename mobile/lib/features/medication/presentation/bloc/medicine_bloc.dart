import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:mobile/features/medication/domain/entities/medicine_log.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/medicine.dart';
import '../../domain/usecases/add_medicine_usecase.dart';
import '../../domain/usecases/delete_medicine_usecase.dart';
import '../../domain/usecases/get_daily_logs_usecase.dart';
import '../../domain/usecases/get_medicine_by_id_usecase.dart';
import '../../domain/usecases/get_medicines_usecase.dart';
import '../../domain/usecases/mark_medicine_as_taken_usecase.dart';
import '../../domain/usecases/update_medicine_usecase.dart';
import 'medicine_event.dart';
import 'medicine_state.dart';

@injectable
class MedicineBloc extends Bloc<MedicineEvent, MedicineState> {
  final GetDailyLogsUseCase getDailyLogsUseCase;
  final GetMedicinesUseCase getMedicinesUseCase;
  final GetMedicineByIdUseCase getMedicineByIdUseCase;
  final AddMedicineUseCase addMedicine;
  final UpdateMedicineUseCase updateMedicine;
  final DeleteMedicineUseCase deleteMedicine;
  final MarkMedicineAsTakenUseCase markMedicineAsTaken;

  DateTime _currentSelectedDate = DateTime.now();
  String? _currentPatientId;

  MedicineBloc({
    required this.getDailyLogsUseCase,
    required this.getMedicinesUseCase,
    required this.getMedicineByIdUseCase,
    required this.addMedicine,
    required this.updateMedicine,
    required this.deleteMedicine,
    required this.markMedicineAsTaken,
  }) : super(MedicineInitial()) {
    on<LoadDailyMedicinesEvent>(_onLoadDailyMedications);
    on<AddMedicineEvent>(_onAddMedicine);
    on<UpdateMedicineEvent>(_onUpdateMedicine);
    on<DeleteMedicineEvent>(_onDeleteMedicine);
    on<MarkAsTakenEvent>(_onMarkAsTaken);
    on<ResetMedications>(_onResetMedications);
    on<LoadMedicineDetailsEvent>(_onLoadMedicineDetails);
    on<LoadAllMedicinesEvent>(_onLoadAllMedicines);
  }

  void _onResetMedications(
    ResetMedications event,
    Emitter<MedicineState> emit,
  ) {
    _currentPatientId = null;
    emit(MedicineInitial());
  }

  Future<void> _onLoadDailyMedications(
    LoadDailyMedicinesEvent event,
    Emitter<MedicineState> emit,
  ) async {
    try {
      final currentState = state;
      List<Medicine> currentAllMedicines = [];
      if (currentState is MedicineLoaded) {
        currentAllMedicines = currentState.allMedicines;
      }

      if (!(event.silent && currentState is MedicineLoaded)) {
        emit(MedicineLoading());
      }
      _currentSelectedDate = event.selectedDate;

      String patientId = event.patientId;
      if (patientId.isEmpty) {
        patientId = _currentPatientId ?? '';
      }

      if (patientId.isEmpty) {
        emit(
          const MedicineError(
            'Hasta bilgisi henüz yüklenemedi. Lütfen tekrar deneyin.',
          ),
        );
        return;
      }

      _currentPatientId = patientId;

      if (event.loadMedicinesList) {
        final logsResult = await getDailyLogsUseCase(
          patientId,
          event.selectedDate,
        );
        final medicinesResult = await getMedicinesUseCase(patientId);

        logsResult.fold(
          (failure) => emit(MedicineError(_mapFailureToMessage(failure))),
          (logs) {
            medicinesResult.fold(
              (failure) => emit(MedicineError(_mapFailureToMessage(failure))),
              (allMedicines) => emit(
                MedicineLoaded(
                  medicines: logs,
                  allMedicines: allMedicines,
                  selectedDate: _currentSelectedDate,
                  patientId: _currentPatientId,
                ),
              ),
            );
          },
        );
      } else {
        final logsResult = await getDailyLogsUseCase(
          patientId,
          event.selectedDate,
        );
        logsResult.fold(
          (failure) => emit(MedicineError(_mapFailureToMessage(failure))),
          (logs) => emit(
            MedicineLoaded(
              medicines: logs,
              allMedicines: currentAllMedicines,
              selectedDate: _currentSelectedDate,
              patientId: _currentPatientId,
            ),
          ),
        );
      }
    } finally {
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.complete();
      }
    }
  }

  Future<void> _onLoadAllMedicines(
    LoadAllMedicinesEvent event,
    Emitter<MedicineState> emit,
  ) async {
    final currentState = state;
    List<MedicineLog> currentLogs = [];
    DateTime selectedDate = _currentSelectedDate;

    if (currentState is MedicineLoaded) {
      currentLogs = currentState.medicines;
      selectedDate = currentState.selectedDate;
    }

    final result = await getMedicinesUseCase(event.patientId);
    result.fold(
      (failure) => emit(MedicineError(_mapFailureToMessage(failure))),
      (allMedicines) => emit(
        MedicineLoaded(
          medicines: currentLogs,
          allMedicines: allMedicines,
          selectedDate: selectedDate,
          patientId: event.patientId,
        ),
      ),
    );
  }

  Future<void> _onAddMedicine(
    AddMedicineEvent event,
    Emitter<MedicineState> emit,
  ) async {
    final currentState = state;
    emit(MedicineLoading());

    final result = await addMedicine(event.medication);

    result.fold(
      (failure) => emit(MedicineError(_mapFailureToMessage(failure))),
      (_) {
        List<MedicineLog> medicines = [];
        List<Medicine> allMedicines = [];
        DateTime selectedDate = _currentSelectedDate;
        String? patientId = _currentPatientId;
        Medicine? selectedMedicineDetails;

        if (currentState is MedicineLoaded) {
          medicines = currentState.medicines;
          allMedicines = currentState.allMedicines;
          selectedDate = currentState.selectedDate;
          patientId = currentState.patientId;
          selectedMedicineDetails = currentState.selectedMedicineDetails;
        }

        emit(
          MedicineOperationSuccess(
            'İlaç başarıyla eklendi.',
            medicines: medicines,
            allMedicines: allMedicines,
            selectedDate: selectedDate,
            patientId: patientId,
            selectedMedicineDetails: selectedMedicineDetails,
          ),
        );
        if (_currentPatientId != null && _currentPatientId!.isNotEmpty) {
          add(
            LoadDailyMedicinesEvent(
              _currentPatientId!,
              _currentSelectedDate,
              loadMedicinesList: true,
            ),
          );
        }
      },
    );
  }

  Future<void> _onUpdateMedicine(
    UpdateMedicineEvent event,
    Emitter<MedicineState> emit,
  ) async {
    final currentState = state;
    emit(MedicineLoading());

    final result = await updateMedicine(event.medication);

    result.fold(
      (failure) => emit(MedicineError(_mapFailureToMessage(failure))),
      (updatedMedicine) {
        List<MedicineLog> medicines = [];
        List<Medicine> allMedicines = [];
        DateTime selectedDate = _currentSelectedDate;
        String? patientId = _currentPatientId;

        if (currentState is MedicineLoaded) {
          medicines = currentState.medicines;
          allMedicines = currentState.allMedicines
              .map((m) => m.id == updatedMedicine.id ? updatedMedicine : m)
              .toList();
          selectedDate = currentState.selectedDate;
          patientId = currentState.patientId;
        }

        emit(
          MedicineOperationSuccess(
            'İlaç başarıyla güncellendi.',
            medicines: medicines,
            allMedicines: allMedicines,
            selectedDate: selectedDate,
            patientId: patientId,
            selectedMedicineDetails: updatedMedicine,
          ),
        );
        if (_currentPatientId != null && _currentPatientId!.isNotEmpty) {
          add(
            LoadDailyMedicinesEvent(
              _currentPatientId!,
              _currentSelectedDate,
              loadMedicinesList: true,
            ),
          );
        }
      },
    );
  }

  Future<void> _onDeleteMedicine(
    DeleteMedicineEvent event,
    Emitter<MedicineState> emit,
  ) async {
    final currentState = state;
    emit(MedicineLoading());

    final result = await deleteMedicine(event.id);

    result.fold(
      (failure) => emit(MedicineError(_mapFailureToMessage(failure))),
      (_) {
        List<MedicineLog> medicines = [];
        List<Medicine> allMedicines = [];
        DateTime selectedDate = _currentSelectedDate;
        String? patientId = _currentPatientId;
        Medicine? selectedMedicineDetails;

        if (currentState is MedicineLoaded) {
          medicines = currentState.medicines
              .where((m) => m.medicineId != event.id && m.id != event.id)
              .toList();
          allMedicines = currentState.allMedicines
              .where((m) => m.id != event.id)
              .toList();
          selectedDate = currentState.selectedDate;
          patientId = currentState.patientId;
          selectedMedicineDetails = currentState.selectedMedicineDetails;
        }

        emit(
          MedicineOperationSuccess(
            'İlaç başarıyla silindi.',
            medicines: medicines,
            allMedicines: allMedicines,
            selectedDate: selectedDate,
            patientId: patientId,
            selectedMedicineDetails: selectedMedicineDetails,
          ),
        );
        if (_currentPatientId != null && _currentPatientId!.isNotEmpty) {
          add(
            LoadDailyMedicinesEvent(
              _currentPatientId!,
              _currentSelectedDate,
              loadMedicinesList: true,
              silent: true,
            ),
          );
        }
      },
    );
  }

  Future<void> _onMarkAsTaken(
    MarkAsTakenEvent event,
    Emitter<MedicineState> emit,
  ) async {
    final currentState = state;
    final result = await markMedicineAsTaken(event.id, 1);

    result.fold(
      (failure) {
        emit(MedicineError(_mapFailureToMessage(failure)));
        if (_currentPatientId != null) {
          add(
            LoadDailyMedicinesEvent(_currentPatientId!, _currentSelectedDate),
          );
        }
      },
      (_) {
        List<MedicineLog> medicines = [];
        List<Medicine> allMedicines = [];
        DateTime selectedDate = _currentSelectedDate;
        String? patientId = _currentPatientId;
        Medicine? selectedMedicineDetails;

        if (currentState is MedicineLoaded) {
          medicines = currentState.medicines;
          allMedicines = currentState.allMedicines;
          selectedDate = currentState.selectedDate;
          patientId = currentState.patientId;
          selectedMedicineDetails = currentState.selectedMedicineDetails;
        }

        emit(
          MedicineOperationSuccess(
            'İlaç alındı olarak işaretlendi.',
            medicines: medicines,
            allMedicines: allMedicines,
            selectedDate: selectedDate,
            patientId: patientId,
            selectedMedicineDetails: selectedMedicineDetails,
          ),
        );
        if (_currentPatientId != null) {
          add(
            LoadDailyMedicinesEvent(_currentPatientId!, _currentSelectedDate),
          );
        }
      },
    );
  }

  Future<void> _onLoadMedicineDetails(
    LoadMedicineDetailsEvent event,
    Emitter<MedicineState> emit,
  ) async {
    final currentState = state;
    List<MedicineLog> currentLogs = [];
    List<Medicine> currentAllMedicines = [];
    DateTime selectedDate = _currentSelectedDate;
    String? patientId = _currentPatientId;

    if (currentState is MedicineLoaded) {
      currentLogs = currentState.medicines;
      currentAllMedicines = currentState.allMedicines;
      selectedDate = currentState.selectedDate;
      patientId = currentState.patientId;
    }

    emit(MedicineLoading());
    final result = await getMedicineByIdUseCase(event.medicineId);
    result.fold(
      (failure) => emit(MedicineError(_mapFailureToMessage(failure))),
      (medicine) {
        emit(MedicineDetailsLoaded(medicine));
        emit(
          MedicineLoaded(
            medicines: currentLogs,
            allMedicines: currentAllMedicines,
            selectedDate: selectedDate,
            patientId: patientId,
            selectedMedicineDetails: medicine,
          ),
        );
      },
    );
  }

  String _mapFailureToMessage(Failure failure) => failure.message;
}
